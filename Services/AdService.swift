import Foundation
import GoogleMobileAds
import SwiftUI
import UserMessagingPlatform

/// Centralized AdMob configuration. Release builds use production ad unit IDs.
/// Debug builds, automated tests and screenshot runs use Google's official iOS test ad unit IDs.
public enum AdConfig {
    public static let publisherID = "pub-7744346422044001"
    public static let isTestMode: Bool = {
        #if DEBUG
        return true
        #else
        let process = ProcessInfo.processInfo
        let args = process.arguments
        if args.contains(where: { argument in
            argument == "--screenshot-mode" || argument.hasPrefix("--screenshot-")
                || argument == "--ui-testing" || argument == "-UITesting" || argument == "-UITests"
        }) {
            return true
        }
        let env = process.environment
        return env["XCTestConfigurationFilePath"] != nil
            || env["XCTestBundlePath"] != nil
            || env["XCTestSessionIdentifier"] != nil
            || NSClassFromString("XCTestCase") != nil
        #endif
    }()

    public static var bannerUnitID: String {
        isTestMode ? "ca-app-pub-3940256099942544/2435281174" : "ca-app-pub-7744346422044001/5638434788"
    }
    public static var interstitialUnitID: String {
        isTestMode ? "ca-app-pub-3940256099942544/4411468910" : "ca-app-pub-7744346422044001/5989788579"
    }
    public static var rewardedUnitID: String {
        isTestMode ? "ca-app-pub-3940256099942544/1712485313" : "ca-app-pub-7744346422044001/6079977438"
    }

    /// Always requests non-personalized ads (npa=1) so Solvarra does not track users across apps/websites
    /// and does not require an App Tracking Transparency (ATT) prompt.
    public static func makeRequest() -> Request {
        let request = Request()
        let extras = Extras()
        extras.additionalParameters = ["npa": "1"]
        request.register(extras)
        return request
    }
}

@MainActor
public final class AdService: NSObject, ObservableObject, FullScreenContentDelegate {
    @Published public private(set) var sdkReady = false
    @Published public private(set) var mayRequestAds = false
    @Published public private(set) var privacyOptionsRequired = false
    @Published public private(set) var rewardedReady = false

    public var forceHidden: Bool = false
    private var pacing = AdPacing()
    private let sessionStartMs: Int64 = Int64(Date().timeIntervalSince1970 * 1000)

    private var interstitialAd: InterstitialAd?
    private var rewardedAd: RewardedAd?
    private var isStarted = false

    public func startConsentAndAds() {
        guard !forceHidden, !isStarted else { return }
        isStarted = true

        let params = RequestParameters()
        ConsentInformation.shared.requestConsentInfoUpdate(with: params) { [weak self] error in
            Task { @MainActor [weak self] in
                guard let self else { return }
                if error != nil {
                    self.initializeSDK(consentError: true)
                    return
                }
                do {
                    try await ConsentForm.loadAndPresentIfRequired(from: nil)
                    self.initializeSDK(consentError: false)
                } catch {
                    self.initializeSDK(consentError: true)
                }
            }
        }
    }

    private func initializeSDK(consentError: Bool) {
        let canRequest = ConsentInformation.shared.canRequestAds
        privacyOptionsRequired = ConsentInformation.shared.privacyOptionsRequirementStatus == .required
        guard AdGate.shouldInitSdk(canRequestAds: canRequest, consentError: consentError) else { return }
        mayRequestAds = true
        MobileAds.shared.start { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.sdkReady = true
                await self.preloadInterstitial()
                await self.preloadRewarded()
            }
        }
    }

    public func presentPrivacyOptions() async {
        do {
            try await ConsentForm.presentPrivacyOptionsForm(from: nil)
            privacyOptionsRequired = ConsentInformation.shared.privacyOptionsRequirementStatus == .required
        } catch {
            // No-op if unavailable
        }
    }

    public func shouldShowBanner(isPro: Bool) -> Bool {
        AdGate.showAds(isPro: isPro, forceHidden: forceHidden, mayRequestAds: mayRequestAds, sdkReady: sdkReady)
    }

    public func preloadInterstitial() async {
        guard !forceHidden, sdkReady else { return }
        do {
            let ad = try await InterstitialAd.load(with: AdConfig.interstitialUnitID, request: AdConfig.makeRequest())
            ad.fullScreenContentDelegate = self
            interstitialAd = ad
        } catch {
            interstitialAd = nil
        }
    }

    public func preloadRewarded() async {
        guard !forceHidden, sdkReady else { return }
        do {
            let ad = try await RewardedAd.load(with: AdConfig.rewardedUnitID, request: AdConfig.makeRequest())
            ad.fullScreenContentDelegate = self
            rewardedAd = ad
            rewardedReady = true
        } catch {
            rewardedAd = nil
            rewardedReady = false
        }
    }

    /// Considers showing a frequency-capped interstitial at a calm break (chest close / rekindle).
    public func maybeShowInterstitial(isPro: Bool, bossFight: Bool) {
        pacing.onBreak()
        guard AdGate.showAds(isPro: isPro, forceHidden: forceHidden, mayRequestAds: mayRequestAds, sdkReady: sdkReady) else { return }
        let nowMs = Int64(Date().timeIntervalSince1970 * 1000)
        guard pacing.shouldShow(nowMs: nowMs, sessionStartMs: sessionStartMs, bossFight: bossFight),
              let ad = interstitialAd else { return }
        pacing.onShown(nowMs: nowMs)
        ad.present(from: nil)
    }

    /// Shows an optional rewarded ad and runs onReward if completed.
    public func showRewarded(onReward: @escaping () -> Void, onUnavailable: @escaping () -> Void) {
        guard AdGate.rewardedAllowed(forceHidden: forceHidden, mayRequestAds: mayRequestAds, sdkReady: sdkReady) else {
            onUnavailable()
            return
        }
        guard let ad = rewardedAd else {
            onUnavailable()
            Task { await preloadRewarded() }
            return
        }
        rewardedReady = false
        ad.present(from: nil) {
            onReward()
        }
    }

    // MARK: - FullScreenContentDelegate
    nonisolated public func adDidDismissFullScreenContent(_ ad: FullScreenPresentingAd) {
        Task { @MainActor [weak self] in
            guard let self else { return }
            if ad === self.interstitialAd {
                self.interstitialAd = nil
                await self.preloadInterstitial()
            } else if ad === self.rewardedAd {
                self.rewardedAd = nil
                self.rewardedReady = false
                await self.preloadRewarded()
            }
        }
    }

    nonisolated public func ad(_ ad: FullScreenPresentingAd, didFailToPresentFullScreenContentWithError error: Error) {
        Task { @MainActor [weak self] in
            guard let self else { return }
            if ad === self.interstitialAd {
                self.interstitialAd = nil
                await self.preloadInterstitial()
            } else if ad === self.rewardedAd {
                self.rewardedAd = nil
                self.rewardedReady = false
                await self.preloadRewarded()
            }
        }
    }
}

public struct AdBannerContainer: UIViewRepresentable {
    public let width: CGFloat

    public init(width: CGFloat) {
        self.width = max(320, width)
    }

    public func makeUIView(context: Context) -> BannerView {
        let banner = BannerView(adSize: AdSizeBanner)
        banner.adUnitID = AdConfig.bannerUnitID
        banner.load(AdConfig.makeRequest())
        return banner
    }

    public func updateUIView(_ uiView: BannerView, context: Context) {}
}
