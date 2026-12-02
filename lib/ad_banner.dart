// =============================================================================
//  광고 배너 자리 — AdConfig · AdBannerSlot
// =============================================================================
//
//  화면에서 광고가 들어갈 '자리'를 이 파일 하나로 관리합니다.
//  앱 셸(RootShell) 의 하단 NavigationBar 바로 아래(화면 맨 밑)에 붙어, 직원 모드 · 관리자 모드
//  어느 탭에서도 같은 높이(52dp)로 보입니다. 로그인 · 가입 화면에는 넣지 않습니다.
//
//  ▶ 실제 광고를 붙일 때 ID 는 [AdConfig.current] 한 곳에만 넣으면 됩니다.
//    (아래 AdConfig 주석에 항목별로 어디서 값을 가져오는지 적어 두었습니다)
//
//  ▶ 지금 상태 — 광고 ID 가 모두 비어 있어 표준 모바일 배너 크기(320x50 느낌)의
//    'AD' 배지 + "광고 배너 영역 · 웹(AdSense) / 앱(AdMob) 연동 자리" 미리보기를
//    그립니다. 실제 광고 게재(AdSense 스크립트 · AdMob SDK)는 아래 [AdBannerSlot]
//    안의 '연동 지점' 주석 자리에 이어 붙이면 되고, 그때까지는 이 미리보기가
//    자리 크기(레이아웃)를 그대로 지켜 줍니다.
//
//  ▶ AdSense / AdMob 없이 바로 쓸 수 있는 '직접 제휴 배너'도 있습니다.
//    [AdConfig.current] 의 directBanner 에 문구·이미지·링크를 넣으면
//    그 배너가 미리보기보다 먼저 표시됩니다.
// =============================================================================

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'ad_link_opener.dart';

/// 광고 배너의 기본 높이 — 모바일 표준 배너(320x50)에 맞춘 52dp.
/// 화면 폭이 좁아도 이 높이는 그대로 두고 글자만 줄여 그립니다.
const double kAdBannerHeight = 52;

/// 광고 배너 전체 폭 상한 — 넓은 화면(PC)에서 배너가 화면 끝까지 늘어나지 않게.
const double kAdBannerMaxWidth = 520;

// -----------------------------------------------------------------------------
// 설정
// -----------------------------------------------------------------------------

/// 직접 넣는 제휴 배너 (AdSense · AdMob 없이 쓸 때)
@immutable
class DirectAdBanner {
  const DirectAdBanner({
    this.headline = '',
    this.subline = '',
    this.imageUrl = '',
    this.linkUrl = '',
    this.badgeText = 'AD',
  });

  /// 굵게 나오는 한 줄 문구 (예: '철근 · 자재 견적 비교')
  final String headline;

  /// 작게 나오는 보조 문구 (예: '건설 자재 최저가 견적 받기')
  final String subline;

  /// 배너 이미지 주소(https). 비우면 문구만 나옵니다.
  final String imageUrl;

  /// 배너를 눌렀을 때 열 링크. 비우면 눌러도 아무 일도 하지 않습니다.
  final String linkUrl;

  /// 왼쪽 배지 글자 (기본 'AD')
  final String badgeText;

  /// 문구나 이미지가 하나라도 있으면 이 배너를 그립니다.
  bool get isReady => headline.trim().isNotEmpty || imageUrl.trim().isNotEmpty;

  DirectAdBanner copyWith({
    String? headline,
    String? subline,
    String? imageUrl,
    String? linkUrl,
    String? badgeText,
  }) {
    return DirectAdBanner(
      headline: headline ?? this.headline,
      subline: subline ?? this.subline,
      imageUrl: imageUrl ?? this.imageUrl,
      linkUrl: linkUrl ?? this.linkUrl,
      badgeText: badgeText ?? this.badgeText,
    );
  }
}

/// 광고 설정 — **광고 ID 는 여기 한 곳에만 넣으면 됩니다.**
@immutable
class AdConfig {
  const AdConfig({
    this.webAdsenseClient = '',
    this.webAdsenseSlot = '',
    this.androidAdMobBannerUnitId = '',
    this.iosAdMobBannerUnitId = '',
    this.directBanner = const DirectAdBanner(),
    this.showPlaceholder = true,
    this.height = kAdBannerHeight,
  });

  /// ▶▶ 실제 광고 ID 입력 자리 (여기만 고치면 됩니다) ◀◀
  ///
  /// 1) 웹 — Google AdSense
  ///    · AdSense(https://adsense.google.com) → 광고 → 광고 단위 → 디스플레이 광고
  ///      → '반응형' 광고 단위를 만들면 아래 두 값이 나옵니다.
  ///    · webAdsenseClient : 'ca-pub-0000000000000000'  (계정 ID, ca-pub- 로 시작)
  ///    · webAdsenseSlot   : '1234567890'               (광고 단위 ID, 숫자)
  ///    · 값을 넣은 뒤에는 web/index.html <head> 에 AdSense 스크립트
  ///      (<script async src="https://pagead2.googlesyndication.com/pagead/js/adsbygoogle.js?client=ca-pub-...">)
  ///      를 추가하고, ad_banner.dart 의 [AdBannerSlot] '웹 AdSense 연동 지점' 주석
  ///      자리에 <ins class="adsbygoogle"> 슬롯을 그려 주세요.
  ///
  /// 2) 앱 — Google AdMob
  ///    · AdMob(https://admob.google.com) → 앱 → 광고 단위 → '배너'
  ///    · androidAdMobBannerUnitId : 'ca-app-pub-0000000000000000/0000000000'
  ///    · iosAdMobBannerUnitId     : 'ca-app-pub-0000000000000000/0000000000'
  ///    · 값이 있으면 pubspec.yaml 에 google_mobile_ads 를 추가하고, [AdBannerSlot] 의
  ///      '앱 AdMob 연동 지점' 주석 자리에서 BannerAd 를 만들어 올리면 됩니다.
  ///
  /// 3) 직접 제휴 배너 — 위 두 가지 없이 지금 바로 쓸 수 있습니다.
  ///    · directBanner 에 문구 · 이미지 · 링크를 넣으면 그 배너가 표시됩니다.
  ///
  /// 4) showPlaceholder — 광고 ID 가 비어 있을 때 그리는 미리보기.
  ///    · true  : 'AD' 배지 + '광고 배너 영역 · 웹(AdSense) / 앱(AdMob) 연동 자리'
  ///    · false : 광고 ID 가 없으면 배너 자체를 숨깁니다(자리도 차지하지 않음).
  static const AdConfig current = AdConfig(
    // ── 1) 웹 · AdSense ───────────────────────────────────────────────
    webAdsenseClient: '', // 예: 'ca-pub-1234567890123456'
    webAdsenseSlot: '', //   예: '1234567890'

    // ── 2) 앱 · AdMob ────────────────────────────────────────────────
    androidAdMobBannerUnitId: '', // 예: 'ca-app-pub-.../...'
    iosAdMobBannerUnitId: '', //     예: 'ca-app-pub-.../...'

    // ── 3) 직접 제휴 배너 (지금은 비어 있음) ─────────────────────────
    directBanner: DirectAdBanner(),

    // ── 4) 미리보기 ──────────────────────────────────────────────────
    showPlaceholder: true,
    height: kAdBannerHeight,
  );

  final String webAdsenseClient;
  final String webAdsenseSlot;
  final String androidAdMobBannerUnitId;
  final String iosAdMobBannerUnitId;
  final DirectAdBanner directBanner;

  /// 광고 ID 가 없을 때 미리보기를 그릴지
  final bool showPlaceholder;

  /// 배너 카드 높이 (기본 52dp)
  final double height;

  /// 웹 AdSense 광고 단위가 설정되어 있는지 (계정 ID + 광고 단위 ID 모두 필요)
  bool get hasWebAdsense =>
      webAdsenseClient.trim().isNotEmpty && webAdsenseSlot.trim().isNotEmpty;

  /// 앱 AdMob 배너 단위가 하나라도 설정되어 있는지
  bool get hasMobileAdMob =>
      androidAdMobBannerUnitId.trim().isNotEmpty ||
      iosAdMobBannerUnitId.trim().isNotEmpty;

  /// 어떤 광고든 ID 가 설정되어 있는지
  bool get hasAnyAdId => hasWebAdsense || hasMobileAdMob;

  AdConfig copyWith({
    String? webAdsenseClient,
    String? webAdsenseSlot,
    String? androidAdMobBannerUnitId,
    String? iosAdMobBannerUnitId,
    DirectAdBanner? directBanner,
    bool? showPlaceholder,
    double? height,
  }) {
    return AdConfig(
      webAdsenseClient: webAdsenseClient ?? this.webAdsenseClient,
      webAdsenseSlot: webAdsenseSlot ?? this.webAdsenseSlot,
      androidAdMobBannerUnitId:
          androidAdMobBannerUnitId ?? this.androidAdMobBannerUnitId,
      iosAdMobBannerUnitId:
          iosAdMobBannerUnitId ?? this.iosAdMobBannerUnitId,
      directBanner: directBanner ?? this.directBanner,
      showPlaceholder: showPlaceholder ?? this.showPlaceholder,
      height: height ?? this.height,
    );
  }
}

// -----------------------------------------------------------------------------
// 위젯
// -----------------------------------------------------------------------------

/// 하단 고정 광고 배너 자리.
///
/// [RootShell] 의 bottomNavigationBar 를 `Column(NavigationBar, 배너)` 로 묶어
/// 모든 탭에서 같은 자리(화면 맨 밑)를 지킵니다. (입력창 · 스크롤 내용은 가리지 않음)
class AdBannerSlot extends StatelessWidget {
  const AdBannerSlot({
    super.key,
    this.config = AdConfig.current,
    this.onBannerTap,
  });

  /// 광고 설정 (기본값은 [AdConfig.current])
  final AdConfig config;

  /// 직접 배너를 눌렀을 때 앱에서 직접 열고 싶으면 넘깁니다.
  /// (예: url_launcher 로 새 창 열기) 넘기지 않으면 [DirectAdBanner.linkUrl] 을 씁니다.
  final VoidCallback? onBannerTap;

  @override
  Widget build(BuildContext context) {
    final Widget? card = _buildCard(context);
    if (card == null) return const SizedBox.shrink();

    final ColorScheme scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.surface,
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(color: scheme.outlineVariant, width: 0.6),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
          child: Center(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: kAdBannerMaxWidth),
              child: SizedBox(
                width: double.infinity,
                height: config.height,
                child: card,
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// 배너 내용을 고릅니다 — 직접 제휴 배너 → (없으면) 미리보기 → (그것도 없으면) 숨김
  ///
  /// ┌─ 웹 AdSense 연동 지점 ───────────────────────────────────────────┐
  /// │ config.hasWebAdsense 가 true 일 때 이 자리에서 AdSense 광고 단위를  │
  /// │ 그립니다. Flutter 웹에서는 HtmlElementView(platform view) 로         │
  /// │ <ins class="adsbygoogle"> 를 올리고, web/index.html 에 AdSense       │
  /// │ 스크립트를 추가합니다. (지금은 ID 가 비어 있어 미리보기를 그립니다)   │
  /// └──────────────────────────────────────────────────────────────────┘
  /// ┌─ 앱 AdMob 연동 지점 ────────────────────────────────────────────┐
  /// │ config.hasMobileAdMob 이 true 일 때 google_mobile_ads 의 BannerAd  │
  /// │ 를 만들어 AdWidget 으로 그립니다. (Android · iOS 앱 빌드에서만)      │
  /// └──────────────────────────────────────────────────────────────────┘
  Widget? _buildCard(BuildContext context) {
    if (config.directBanner.isReady) {
      return _DirectBannerCard(
        banner: config.directBanner,
        onTap: _handleDirectBannerTap(context),
      );
    }
    if (!config.showPlaceholder) return null;
    return _PlaceholderCard(config: config);
  }

  VoidCallback? _handleDirectBannerTap(BuildContext context) {
    final VoidCallback? override = onBannerTap;
    if (override != null) return override;
    if (config.directBanner.linkUrl.trim().isEmpty) return null;
    return () => _openDirectBannerLink(context, config.directBanner.linkUrl);
  }

  Future<void> _openDirectBannerLink(BuildContext context, String url) async {
    final bool opened = await openAdLink(url);
    if (opened || !context.mounted) return;

    // 웹이 아니거나 새 창이 막힌 경우 — 링크를 복사해 두고 안내합니다.
    try {
      await Clipboard.setData(ClipboardData(text: url));
    } catch (_) {
      // 클립보드가 막혀도 화면은 그대로 둡니다.
    }
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('광고 링크를 복사했습니다 · $url')),
    );
  }
}

/// 미리보기 — 실제 광고 ID 가 없을 때 자리 크기를 지켜 주는 카드
class _PlaceholderCard extends StatelessWidget {
  const _PlaceholderCard({required this.config});

  final AdConfig config;

  String get _caption {
    if (config.hasWebAdsense) return '광고 배너 영역 · AdSense 광고 단위 연결됨';
    if (config.hasMobileAdMob) return '광고 배너 영역 · AdMob 배너 연결됨';
    return '광고 배너 영역 · 웹(AdSense) / 앱(AdMob) 연동 자리';
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Row(
        children: <Widget>[
          const AdBadge(),
          const SizedBox(width: 10),
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                _caption,
                maxLines: 1,
                style: theme.textTheme.labelMedium?.copyWith(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: scheme.onSurfaceVariant,
                  letterSpacing: -0.1,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Icon(Icons.image_outlined, size: 16, color: scheme.outline),
        ],
      ),
    );
  }
}

/// 직접 제휴 배너 카드
class _DirectBannerCard extends StatelessWidget {
  const _DirectBannerCard({required this.banner, this.onTap});

  final DirectAdBanner banner;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final String imageUrl = banner.imageUrl.trim();

    final Widget content = Container(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Row(
        children: <Widget>[
          AdBadge(label: banner.badgeText),
          const SizedBox(width: 10),
          if (imageUrl.isNotEmpty) ...<Widget>[
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: Image.network(
                imageUrl,
                width: 36,
                height: 36,
                fit: BoxFit.cover,
                errorBuilder: (BuildContext context, Object error, StackTrace? stack) =>
                    Icon(Icons.broken_image_outlined,
                        size: 18, color: scheme.outline),
              ),
            ),
            const SizedBox(width: 10),
          ],
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  banner.headline,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: scheme.onSurface,
                  ),
                ),
                if (banner.subline.trim().isNotEmpty)
                  Text(
                    banner.subline,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall?.copyWith(
                      fontSize: 10.5,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
          ),
          if (onTap != null) ...<Widget>[
            const SizedBox(width: 8),
            Icon(Icons.open_in_new_rounded,
                size: 16, color: scheme.onSurfaceVariant),
          ],
        ],
      ),
    );

    if (onTap == null) return content;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: content,
      ),
    );
  }
}

/// 'AD' 배지 — 광고임을 분명히 알리는 표식 (AdSense · AdMob 정책상 필요)
class AdBadge extends StatelessWidget {
  const AdBadge({super.key, this.label = 'AD'});

  final String label;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10,
          height: 1.2,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.4,
          color: scheme.onSurfaceVariant,
        ),
      ),
    );
  }
}
