// Tarn 的单站点常量。
//
// 这个文件以前由多品牌脚本生成（Tarn 单品牌）。
// Tarn 只服务 iOS 且只有一个品牌：二进制里不能再出现其它站点的名称、slug、
// OSS 地址或镜像路径，因此这里固定为 Tarn 自己的值，不要再塞回多品牌数据。

/// 站点 id
const genSiteId = 'tarn';

/// 中文品牌名（界面中文显示）
const genSiteNameZh = 'Tarn';

/// 英文内部标识：日志打码用，二进制里只允许出现这一个 slug
const genSiteNameEn = 'tarn';

/// 界面显示用英文名（App 名、安装包名）
const genSiteDisplayNameEn = 'Tarn';

/// URL Scheme（深链）
const genSiteScheme = 'tarn';

/// 品牌官网
const genSiteWebsite = 'https://tarn.sudoej2.com';

/// 自更新用的 GitHub 仓库（owner/repo）。iOS 走 App Store 更新，留空。
const genSiteReleaseRepo = '';

/// 订阅镜像探活端点（只替换 path）。Tarn 不做镜像探活，留空。
const genSiteMirrorProbePath = '';

/// Linux helper 的 unix socket。iOS 不用，留空。
const genSiteHelperSocketPath = '';

/// 远程配置 OSS 地址。Tarn 没有远程商店配置，留空。
const genSiteOssUrls = <String>[];
