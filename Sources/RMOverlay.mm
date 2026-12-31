//
//  RizlineMod 设置页（仿游戏原生斜切风格）+ 悬浮球
//

#import "RMCommon.h"
#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#include <math.h>

typedef NS_ENUM(NSInteger, RMRowTag) {
    RMRowAutoPlay = 100,
    RMRowNoBad,
    RMRowFreeHold,
    RMRowLockHP,
    RMRowUnlockAll,
    RMRowBallShow,
    RMRowAutoHide,
    RMRowAutoDemo,
    RMRowDownloadAssets,
};

@interface RMSettingsController : UIViewController
@property (nonatomic, copy) void (^onDismiss)(void);
@end

@interface RMLogViewController : UIViewController
@end

static UIWindow *gBallWindow = nil;
static UIWindow *gPanelWindow = nil;
static UILabel *gStatusLabel = nil;
static NSTimer *gStatusTimer = nil;

static UIColor *RMBGColor(void) { return [UIColor colorWithRed:0.043 green:0.055 blue:0.078 alpha:1]; }
static UIColor *RMAccentColor(void) { return [UIColor colorWithRed:0.35 green:0.75 blue:1.0 alpha:1]; }

// ---------------------------------------------------------------------------
// 斜切路径（游戏 UI 的平行四边形风格）
// ---------------------------------------------------------------------------
static UIBezierPath *RMSlant(CGRect r, CGFloat ratio) {
    CGFloat cut = MIN(r.size.height * ratio, r.size.width * 0.4);
    UIBezierPath *p = [UIBezierPath bezierPath];
    [p moveToPoint:CGPointMake(CGRectGetMinX(r) + cut, CGRectGetMinY(r))];
    [p addLineToPoint:CGPointMake(CGRectGetMaxX(r), CGRectGetMinY(r))];
    [p addLineToPoint:CGPointMake(CGRectGetMaxX(r) - cut, CGRectGetMaxY(r))];
    [p addLineToPoint:CGPointMake(CGRectGetMinX(r), CGRectGetMaxY(r))];
    [p closePath];
    return p;
}

@interface RMCardView : UIView
@property (nonatomic, strong) UIColor *fillColor;
@end

@implementation RMCardView
- (instancetype)initWithFrame:(CGRect)frame {
    if ((self = [super initWithFrame:frame])) {
        self.backgroundColor = UIColor.clearColor;
        self.opaque = NO;
        self.fillColor = [UIColor colorWithWhite:1 alpha:0.07];
    }
    return self;
}
- (void)setFillColor:(UIColor *)fillColor {
    _fillColor = fillColor;
    [self setNeedsDisplay];
}
- (void)drawRect:(CGRect)rect {
    [self.fillColor setFill];
    [RMSlant(self.bounds, 0.26) fill];
}
@end

// ---------------------------------------------------------------------------
// 斜切开关
// ---------------------------------------------------------------------------
@interface RMToggle : UIControl
@property (nonatomic, assign) BOOL on;
@end

@implementation RMToggle
- (instancetype)initWithFrame:(CGRect)frame {
    if ((self = [super initWithFrame:frame])) {
        self.backgroundColor = UIColor.clearColor;
        self.opaque = NO;
        [self addTarget:self action:@selector(flip) forControlEvents:UIControlEventTouchUpInside];
    }
    return self;
}
- (void)setOn:(BOOL)on {
    _on = on;
    [self setNeedsDisplay];
}
- (void)flip {
    self.on = !self.on;
    [self sendActionsForControlEvents:UIControlEventValueChanged];
}
- (void)drawRect:(CGRect)rect {
    CGRect r = self.bounds;
    [RMSlant(CGRectInset(r, 0, r.size.height * 0.18), 0.26) addClip];
    [[UIColor colorWithWhite:0 alpha:0.45] setFill];
    UIRectFill(r);
    CGRect knob = CGRectMake(self.on ? r.size.width * 0.52 : 0, r.size.height * 0.18,
                             r.size.width * 0.48, r.size.height * 0.64);
    UIColor *knobColor = self.on ? UIColor.whiteColor : [UIColor colorWithWhite:1 alpha:0.35];
    [knobColor setFill];
    [RMSlant(knob, 0.26) fill];
    NSString *t = self.on ? @"ON" : @"OFF";
    NSMutableParagraphStyle *ps = [NSMutableParagraphStyle new];
    ps.alignment = NSTextAlignmentCenter;
    UIColor *tc = self.on ? UIColor.blackColor : [UIColor colorWithWhite:1 alpha:0.75];
    [t drawInRect:CGRectInset(r, 0, r.size.height * 0.22)
        withAttributes:@{NSFontAttributeName:[UIFont boldSystemFontOfSize:11],
                         NSForegroundColorAttributeName:tc,
                         NSParagraphStyleAttributeName:ps}];
}
- (void)setHighlighted:(BOOL)highlighted {
    [super setHighlighted:highlighted];
    self.alpha = highlighted ? 0.6 : 1.0;
}
@end

// ---------------------------------------------------------------------------
// 斜切分类栏
// ---------------------------------------------------------------------------
@interface RMTabBar : UIView
@property (nonatomic, copy) void (^onSelect)(NSInteger index);
@property (nonatomic, assign) NSInteger selectedIndex;
@end

@implementation RMTabBar {
    NSArray<UIButton *> *_buttons;
}
- (instancetype)initWithFrame:(CGRect)frame {
    if ((self = [super initWithFrame:frame])) {
        self.backgroundColor = UIColor.clearColor;
        self.opaque = NO;
        NSArray *names = @[@"玩法", @"资源", @"界面", @"诊断"];
        NSMutableArray *bs = [NSMutableArray array];
        for (NSInteger i = 0; i < names.count; i++) {
            UIButton *b = [UIButton buttonWithType:UIButtonTypeCustom];
            b.tag = i;
            b.titleLabel.font = [UIFont boldSystemFontOfSize:13];
            [b setTitle:names[i] forState:UIControlStateNormal];
            [b addTarget:self action:@selector(onTap:) forControlEvents:UIControlEventTouchUpInside];
            [self addSubview:b];
            [bs addObject:b];
        }
        _buttons = bs;
        self.selectedIndex = 0;
    }
    return self;
}
- (void)setSelectedIndex:(NSInteger)index {
    _selectedIndex = index;
    for (UIButton *b in _buttons) {
        BOOL sel = (b.tag == index);
        [b setTitleColor:sel ? UIColor.blackColor : [UIColor colorWithWhite:1 alpha:0.8]
                 forState:UIControlStateNormal];
    }
    [self setNeedsDisplay];
}
- (void)onTap:(UIButton *)sender {
    self.selectedIndex = sender.tag;
    if (self.onSelect) self.onSelect(sender.tag);
}
- (void)drawRect:(CGRect)rect {
    CGFloat cut = 40 * 0.26;
    CGFloat slot = (self.bounds.size.width - cut) / MAX(1, _buttons.count);
    [[UIColor colorWithWhite:0 alpha:0.45] setFill];
    [RMSlant(CGRectMake(0, 3, self.bounds.size.width, 34), 0.26) fill];
    [UIColor.whiteColor setFill];
    [RMSlant(CGRectMake(slot * self.selectedIndex, 0, slot + cut, 40), 0.26) fill];
}
- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat cut = 40 * 0.26;
    CGFloat slot = (self.bounds.size.width - cut) / MAX(1, _buttons.count);
    for (NSInteger i = 0; i < _buttons.count; i++) {
        _buttons[i].frame = CGRectMake(i * slot + cut / 2, 0, slot, 40);
    }
}
@end

// ---------------------------------------------------------------------------
// 悬浮球
// ---------------------------------------------------------------------------
static void rm_open_panel(NSInteger tab = 0);

@interface RMBallView : UIView
@end

@implementation RMBallView
- (instancetype)initWithFrame:(CGRect)frame {
    if ((self = [super initWithFrame:frame])) {
        CGFloat side = frame.size.width;
        self.backgroundColor = UIColor.clearColor;
        self.layer.cornerRadius = side / 2;
        self.layer.masksToBounds = NO;
        self.layer.borderWidth = 1.0 / UIScreen.mainScreen.scale;
        self.layer.borderColor = [UIColor colorWithWhite:1 alpha:0.55].CGColor;
        self.layer.shadowColor = UIColor.blackColor.CGColor;
        self.layer.shadowOpacity = 0.30;
        self.layer.shadowRadius = 7;
        self.layer.shadowOffset = CGSizeMake(0, 2);

        CAGradientLayer *g = [CAGradientLayer layer];
        g.frame = self.bounds;
        g.cornerRadius = side / 2;
        g.colors = @[(id)[UIColor colorWithRed:0.42 green:0.82 blue:1.0 alpha:0.96].CGColor,
                     (id)[UIColor colorWithRed:0.13 green:0.44 blue:0.92 alpha:0.96].CGColor];
        g.startPoint = CGPointMake(0.15, 0.0);
        g.endPoint = CGPointMake(0.9, 1.0);
        [self.layer addSublayer:g];

        CAGradientLayer *shine = [CAGradientLayer layer];
        shine.frame = CGRectMake(side * 0.10, side * 0.05, side * 0.80, side * 0.42);
        shine.cornerRadius = side * 0.21;
        shine.colors = @[(id)[UIColor colorWithWhite:1 alpha:0.35].CGColor,
                         (id)[UIColor colorWithWhite:1 alpha:0.0].CGColor];
        shine.startPoint = CGPointMake(0.5, 0.0);
        shine.endPoint = CGPointMake(0.5, 1.0);
        [self.layer addSublayer:shine];

        UILabel *l = [[UILabel alloc] initWithFrame:self.bounds];
        l.text = @"R";
        l.textAlignment = NSTextAlignmentCenter;
        l.font = [UIFont systemFontOfSize:side * 0.44 weight:UIFontWeightSemibold];
        l.textColor = [UIColor colorWithWhite:1 alpha:0.96];
        l.layer.shadowColor = [UIColor colorWithWhite:0 alpha:0.35].CGColor;
        l.layer.shadowOpacity = 1;
        l.layer.shadowRadius = 1.5;
        l.layer.shadowOffset = CGSizeZero;
        l.userInteractionEnabled = NO;
        [self addSubview:l];
        [self addGestureRecognizer:[[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(onPan:)]];
        [self addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(onTap)]];
    }
    return self;
}
- (void)onPan:(UIPanGestureRecognizer *)g {
    UIWindow *win = self.window;
    if (!win) return;
    CGPoint t = [g translationInView:nil];
    CGRect f = win.frame;
    f.origin.x += t.x;
    f.origin.y += t.y;
    CGRect sb = win.windowScene ? win.windowScene.coordinateSpace.bounds : UIScreen.mainScreen.bounds;
    f.origin.x = MAX(0, MIN(sb.size.width - f.size.width, f.origin.x));
    f.origin.y = MAX(24, MIN(sb.size.height - f.size.height - 24, f.origin.y));
    win.frame = f;
    [g setTranslation:CGPointZero inView:nil];
    if (g.state == UIGestureRecognizerStateEnded) {
        NSUserDefaults *d = NSUserDefaults.standardUserDefaults;
        [d setFloat:f.origin.x forKey:@"rm.ball.x"];
        [d setFloat:f.origin.y forKey:@"rm.ball.y"];
    }
}
- (void)onTap { rm_open_panel(); }
@end

// 游玩中：屏幕右缘的小圆点（点一下打开设置，可上下拖动）
@interface RMGameDotView : UIView
@end

@implementation RMGameDotView {
    UIView *_dot;
}

- (instancetype)initWithFrame:(CGRect)frame {
    if ((self = [super initWithFrame:frame])) {
        self.backgroundColor = UIColor.clearColor;
        CGFloat d = 16;
        _dot = [[UIView alloc] initWithFrame:CGRectMake((frame.size.width - d) / 2,
                                                      (frame.size.height - d) / 2, d, d)];
        _dot.backgroundColor = RMAccentColor();
        _dot.alpha = 0.92;
        _dot.layer.cornerRadius = d / 2;
        _dot.layer.borderWidth = 1.0 / UIScreen.mainScreen.scale;
        _dot.layer.borderColor = [UIColor colorWithWhite:1 alpha:0.9].CGColor;
        _dot.userInteractionEnabled = NO;
        [self addSubview:_dot];

        [self addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(onTap)]];
        [self addGestureRecognizer:[[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(onPan:)]];
    }
    return self;
}

// 只有圆点附近 40×40 接收触摸，其余区域放行给游戏
- (BOOL)pointInside:(CGPoint)point withEvent:(UIEvent *)event {
    CGFloat m = 12;
    return CGRectContainsPoint(CGRectInset(self.bounds, -m, -m), point);
}

- (void)onTap { rm_open_panel(); }

- (void)onPan:(UIPanGestureRecognizer *)g {
    UIWindow *win = self.window;
    if (!win) return;
    CGPoint t = [g translationInView:nil];
    CGRect f = win.frame;
    CGRect sb = win.windowScene ? win.windowScene.coordinateSpace.bounds : UIScreen.mainScreen.bounds;
    f.origin.y = MAX(60, MIN(sb.size.height - f.size.height - 60, f.origin.y + t.y));
    win.frame = f;
    [g setTranslation:CGPointZero inView:nil];
    if (g.state == UIGestureRecognizerStateEnded) {
        [NSUserDefaults.standardUserDefaults setFloat:f.origin.y forKey:@"rm.ball.dotY"];
    }
}
@end

static UIWindowScene *rm_active_scene(void) {
    for (UIScene *s in UIApplication.sharedApplication.connectedScenes) {
        if ([s isKindOfClass:UIWindowScene.class]) return (UIWindowScene *)s;
    }
    return nil;
}

// ---------------------------------------------------------------------------
// 设置页
// ---------------------------------------------------------------------------
@interface RMSettingsController ()
@property(nonatomic) NSInteger initialTab;
@end

@implementation RMSettingsController {
    UIView *_card;
    UILabel *_titleLabel;
    UILabel *_subLabel;
    UIScrollView *_scroll;
    UIButton *_closeButton;
    RMTabBar *_tabBar;
    CGFloat _y;
    CGFloat _lastBuildWidth;
    NSInteger _tab;
}

- (BOOL)shouldAutorotate { return NO; }
- (UIInterfaceOrientationMask)supportedInterfaceOrientations { return UIInterfaceOrientationMaskPortrait; }
- (UIInterfaceOrientation)preferredInterfaceOrientationForPresentation { return UIInterfaceOrientationPortrait; }
- (UIStatusBarStyle)preferredStatusBarStyle { return UIStatusBarStyleLightContent; }

- (CGFloat)panelWidth {
    CGFloat w = _card.bounds.size.width;
    return w > 0 ? w : self.view.bounds.size.width;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor colorWithWhite:0 alpha:0.5];

    _card = [[UIView alloc] initWithFrame:CGRectZero];
    _card.backgroundColor = RMBGColor();
    _card.layer.cornerRadius = 18;
    _card.layer.masksToBounds = YES;
    _card.layer.borderWidth = 1.0 / UIScreen.mainScreen.scale;
    _card.layer.borderColor = [UIColor colorWithWhite:1 alpha:0.14].CGColor;
    [self.view addSubview:_card];

    UITapGestureRecognizer *backdrop = [[UITapGestureRecognizer alloc] initWithTarget:self
                                                                              action:@selector(onBackdrop:)];
    backdrop.cancelsTouchesInView = NO;
    [self.view addGestureRecognizer:backdrop];

    _titleLabel = [[UILabel alloc] initWithFrame:CGRectMake(20, 14, 200, 28)];
    _titleLabel.text = @"RizlineMod";
    _titleLabel.font = [UIFont italicSystemFontOfSize:22];
    _titleLabel.textColor = UIColor.whiteColor;
    [_card addSubview:_titleLabel];

    _subLabel = [[UILabel alloc] initWithFrame:CGRectMake(20, 40, 200, 16)];
    _subLabel.text = @"律动轨迹 2.8.0 · 注入版";
    _subLabel.font = [UIFont systemFontOfSize:11];
    _subLabel.textColor = [UIColor colorWithWhite:1 alpha:0.45];
    [_card addSubview:_subLabel];

    _closeButton = [UIButton buttonWithType:UIButtonTypeSystem];
    [_closeButton setTitle:@"✕" forState:UIControlStateNormal];
    [_closeButton setTitleColor:[UIColor colorWithWhite:1 alpha:0.9] forState:UIControlStateNormal];
    _closeButton.titleLabel.font = [UIFont boldSystemFontOfSize:22];
    _closeButton.backgroundColor = [UIColor colorWithWhite:1 alpha:0.10];
    _closeButton.layer.cornerRadius = 20;
    [_closeButton addTarget:self action:@selector(onClose) forControlEvents:UIControlEventTouchUpInside];
    [_card addSubview:_closeButton];

    _tabBar = [[RMTabBar alloc] initWithFrame:CGRectMake(16, 66, 300, 40)];
    __weak RMSettingsController *weakSelf = self;
    _tabBar.onSelect = ^(NSInteger index) {
        RMSettingsController *strongSelf = weakSelf;
        if (!strongSelf) return;
        strongSelf->_tab = index;
        [strongSelf rebuild];
    };
    _tabBar.selectedIndex = _tab = self.initialTab;
    [_card addSubview:_tabBar];

    _scroll = [[UIScrollView alloc] initWithFrame:CGRectMake(0, 112, 300, 300)];
    _scroll.alwaysBounceVertical = YES;
    [_card addSubview:_scroll];

    [self rebuild];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGRect b = self.view.bounds;
    CGFloat w = MIN(b.size.width - 28, 430);
    CGFloat h = b.size.height * 0.55;                 // 半屏
    if (h < 320) h = MIN(b.size.height - 60, 320);
    _card.frame = CGRectMake((b.size.width - w) / 2, (b.size.height - h) / 2, w, h);

    CGFloat cw = _card.bounds.size.width;
    CGFloat ch = _card.bounds.size.height;
    _titleLabel.frame = CGRectMake(20, 14, cw - 90, 28);
    _subLabel.frame = CGRectMake(20, 40, cw - 90, 16);
    _closeButton.frame = CGRectMake(cw - 22 - 40, 14, 40, 40);
    _tabBar.frame = CGRectMake(16, 66, cw - 32, 40);
    _scroll.frame = CGRectMake(0, 112, cw, ch - 112);

    if (fabs(cw - _lastBuildWidth) > 0.5) {
        _lastBuildWidth = cw;
        [self rebuild];
    }
}

- (void)rebuild {
    for (UIView *v in _scroll.subviews) [v removeFromSuperview];
    gStatusLabel = nil;
    _y = 6;

    switch (_tab) {
        case 0: [self buildGameplay]; break;
        case 1: [self buildUnlock]; break;
        case 2: [self buildInterface]; break;
        default: [self buildDiagnostics]; break;
    }
    _scroll.contentSize = CGSizeMake([self panelWidth], _y + 24);
}

// ------------------------------ 玩法 ------------------------------
- (void)buildGameplay {
    [self section:@"判定"];
    [self toggleRow:@"自动游玩（有成绩）"
              detail:@"判定层 AutoPlay：自动命中并正常结算，但不写入排行榜"
                 tag:RMRowAutoPlay on:RMAutoPlay];
    [self toggleRow:@"自动演示（不计成绩）"
              detail:@"官方 AutoPlay / 演示模式：结算不给成绩"
                 tag:RMRowAutoDemo on:RMAutoDemo];
    [self toggleRow:@"无 Bad" detail:@"官方 NoBad：Bad 不扣血、不断连"
                tag:RMRowNoBad on:RMNoBad];
    [self toggleRow:@"自由 Hold" detail:@"官方 FreeHold：长条可以提前松手"
                tag:RMRowFreeHold on:RMFreeHold];
    [self toggleRow:@"锁血" detail:@"每帧把血量压在满血，Miss 也不掉血"
                tag:RMRowLockHP on:RMLockHP];

    UILabel *tip = [[UILabel alloc] initWithFrame:CGRectMake(22, _y, [self panelWidth] - 44, 46)];
    tip.text = @"自动打歌开启后，本局会被游戏标记为 Mod 游玩，不计入排行。"
               @"周赛 / 挑战模式的成绩仍可能上传，建议只在普通模式使用。";
    tip.font = [UIFont systemFontOfSize:11];
    tip.textColor = [UIColor colorWithWhite:1 alpha:0.4];
    tip.numberOfLines = 2;
    [_scroll addSubview:tip];
    _y += 52;
}

// ------------------------------ 资源 ------------------------------
- (void)buildUnlock {
    [self section:@"歌曲解锁"];
    [self toggleRow:@"全曲解锁" detail:@"写入 TrackUnlocked 实际查询的曲目 id（prefix + Level.id）"
                tag:RMRowUnlockAll on:RMUnlockAllSongs];

    [self section:@"歌曲资源"];
    [self buttonRow:@"下载缺失歌曲资源（增量）" action:@selector(onDownloadAssets)];

    UILabel *tip = [[UILabel alloc] initWithFrame:CGRectMake(22, _y, [self panelWidth] - 44, 46)];
    tip.text = @"解锁只作用于本次运行的进程内，重启游戏需重新开启；不会改存档，也不会上传。"
               @"资源下载会跳过已存在的文件。";
    tip.font = [UIFont systemFontOfSize:11];
    tip.textColor = [UIColor colorWithWhite:1 alpha:0.4];
    tip.numberOfLines = 2;
    [_scroll addSubview:tip];
    _y += 52;
}

// ------------------------------ 界面 ------------------------------
- (void)buildInterface {
    [self section:@"悬浮球"];
    [self toggleRow:@"显示悬浮球" detail:@"隐藏前请确认能从 MOD 栏左滑进入第二页，点击最右侧按钮打开设置"
                tag:RMRowBallShow on:RMBallVisible];
    [self toggleRow:@"游玩时自动隐藏" detail:@"进入打歌界面自动收起，避免误触"
                tag:RMRowAutoHide on:RMAutoHideInGame];
    [self sliderRow:@"悬浮球透明度" value:RMBallAlpha min:0.2 max:1.0 action:@selector(onBallAlpha:)];
    [self sliderRow:[NSString stringWithFormat:@"悬浮球大小 %.0f", RMBallSize]
              value:RMBallSize min:40 max:96 action:@selector(onBallSize:)];

    UILabel *tip = [[UILabel alloc] initWithFrame:CGRectMake(22, _y, [self panelWidth] - 44, 40)];
    tip.text = @"悬浮球可拖动；隐藏后轻触屏幕右边缘中部的小圆点即可再次打开设置。游玩时会自动收起。";
    tip.font = [UIFont systemFontOfSize:11];
    tip.textColor = [UIColor colorWithWhite:1 alpha:0.4];
    tip.numberOfLines = 2;
    [_scroll addSubview:tip];
    _y += 46;
}

// ------------------------------ 诊断 ------------------------------
- (void)buildDiagnostics {
    [self section:@"状态"];
    gStatusLabel = [[UILabel alloc] initWithFrame:CGRectMake(22, _y, [self panelWidth] - 44, 108)];
    gStatusLabel.numberOfLines = 0;
    gStatusLabel.font = [UIFont fontWithName:@"Menlo" size:11] ?: [UIFont systemFontOfSize:11];
    gStatusLabel.textColor = [UIColor colorWithWhite:0.8 alpha:1];
    [_scroll addSubview:gStatusLabel];
    _y += 112;

    [self buttonRow:@"查看运行日志" action:@selector(onShowLog)];
    [self buttonRow:@"关闭" action:@selector(onClose)];

    UILabel *tip = [[UILabel alloc] initWithFrame:CGRectMake(22, _y, [self panelWidth] - 44, 40)];
    tip.text = @"本 Mod 只使用 il2cpp 反射与字段写入，不修改游戏代码页，兼容未签名 / TrollStore 环境。";
    tip.font = [UIFont systemFontOfSize:11];
    tip.textColor = [UIColor colorWithWhite:1 alpha:0.4];
    tip.numberOfLines = 2;
    [_scroll addSubview:tip];
    _y += 46;
}

// ------------------------------ 通用行 ------------------------------
- (void)section:(NSString *)title {
    CGFloat w = [self panelWidth] - 28;
    RMCardView *board = [[RMCardView alloc] initWithFrame:CGRectMake(14, _y, w, 30)];
    board.fillColor = [UIColor colorWithWhite:1 alpha:0.11];
    [_scroll addSubview:board];

    UILabel *l = [[UILabel alloc] initWithFrame:CGRectMake(30, 5, w - 60, 20)];
    l.text = title;
    l.font = [UIFont boldSystemFontOfSize:13];
    l.textColor = UIColor.whiteColor;
    [board addSubview:l];
    _y += 36;
}

- (void)toggleRow:(NSString *)title detail:(NSString *)detail tag:(NSInteger)tag on:(BOOL)on {
    CGFloat w = [self panelWidth] - 28;
    RMCardView *card = [[RMCardView alloc] initWithFrame:CGRectMake(14, _y, w, 60)];
    [_scroll addSubview:card];

    UILabel *t = [[UILabel alloc] initWithFrame:CGRectMake(16, 8, w - 110, 20)];
    t.text = title;
    t.font = [UIFont systemFontOfSize:14];
    t.textColor = UIColor.whiteColor;
    t.adjustsFontSizeToFitWidth = YES;
    t.minimumScaleFactor = 0.8;
    [card addSubview:t];

    UILabel *d = [[UILabel alloc] initWithFrame:CGRectMake(16, 29, w - 110, 20)];
    d.text = detail;
    d.font = [UIFont systemFontOfSize:10];
    d.textColor = [UIColor colorWithWhite:1 alpha:0.42];
    d.adjustsFontSizeToFitWidth = YES;
    d.minimumScaleFactor = 0.8;
    [card addSubview:d];

    RMToggle *sw = [[RMToggle alloc] initWithFrame:CGRectMake(w - 84, 14, 70, 32)];
    sw.tag = tag;
    sw.on = on;
    [sw addTarget:self action:@selector(onToggle:) forControlEvents:UIControlEventValueChanged];
    [card addSubview:sw];

    _y += 66;
}

- (void)sliderRow:(NSString *)title value:(CGFloat)value min:(CGFloat)mn max:(CGFloat)mx action:(SEL)action {
    CGFloat w = [self panelWidth] - 28;
    RMCardView *card = [[RMCardView alloc] initWithFrame:CGRectMake(14, _y, w, 78)];
    [_scroll addSubview:card];

    UILabel *t = [[UILabel alloc] initWithFrame:CGRectMake(16, 8, w - 110, 20)];
    t.text = title;
    t.font = [UIFont systemFontOfSize:14];
    t.textColor = UIColor.whiteColor;
    t.tag = 9102;
    [card addSubview:t];

    UILabel *v = [[UILabel alloc] initWithFrame:CGRectMake(w - 96, 8, 80, 20)];
    v.text = [NSString stringWithFormat:@"%.2f", value];
    v.tag = 9001;
    v.textAlignment = NSTextAlignmentRight;
    v.font = [UIFont monospacedDigitSystemFontOfSize:12 weight:UIFontWeightRegular];
    v.textColor = RMAccentColor();
    [card addSubview:v];

    UISlider *sl = [[UISlider alloc] initWithFrame:CGRectMake(16, 36, w - 32, 30)];
    sl.minimumValue = mn;
    sl.maximumValue = mx;
    sl.value = value;
    sl.continuous = YES;
    sl.minimumTrackTintColor = RMAccentColor();
    [sl addTarget:self action:action forControlEvents:UIControlEventValueChanged];
    [card addSubview:sl];

    _y += 84;
}

- (void)buttonRow:(NSString *)title action:(SEL)action {
    CGFloat w = [self panelWidth] - 28;
    UIButton *b = [UIButton buttonWithType:UIButtonTypeSystem];
    b.frame = CGRectMake(14, _y, w, 44);
    [b setTitle:title forState:UIControlStateNormal];
    [b setTitleColor:UIColor.whiteColor forState:UIControlStateNormal];
    b.titleLabel.font = [UIFont systemFontOfSize:14];
    b.backgroundColor = [UIColor colorWithWhite:1 alpha:0.09];
    b.layer.cornerRadius = 8;
    [b addTarget:self action:action forControlEvents:UIControlEventTouchUpInside];
    [_scroll addSubview:b];
    _y += 50;
}

- (void)onDownloadAssets {
    RMStartResourceDownload();
    UIAlertController *a = [UIAlertController alertControllerWithTitle:@"资源下载"
                                                              message:@"已开始增量下载，进度见日志（RizlineMod.log）"
                                                       preferredStyle:UIAlertControllerStyleAlert];
    [a addAction:[UIAlertAction actionWithTitle:@"好" style:UIAlertActionStyleDefault handler:nil]];
    [self presentViewController:a animated:YES completion:nil];
}

// ------------------------------ 事件 ------------------------------
- (void)onToggle:(RMToggle *)sender {
    BOOL on = sender.on;
    switch (sender.tag) {
        case RMRowAutoPlay: RMAutoPlay = on; break;
        case RMRowAutoDemo: RMAutoDemo = on; break;
        case RMRowNoBad: RMNoBad = on; break;
        case RMRowFreeHold: RMFreeHold = on; break;
        case RMRowLockHP: RMLockHP = on; break;
        case RMRowUnlockAll: RMUnlockAllSongs = on; break;
        case RMRowAutoHide:
            RMAutoHideInGame = on;
            RMUpdateBall();
            break;
        case RMRowBallShow:
            RMBallVisible = on;
            RMUpdateBall();
            break;
        default: break;
    }
    [self persist];
    RMApplySettingsNow();
}

- (void)onBallAlpha:(UISlider *)sl {
    RMBallAlpha = sl.value;
    UILabel *lab = [self.view viewWithTag:9001];
    lab.text = [NSString stringWithFormat:@"%.2f", sl.value];
    [self persist];
    RMUpdateBall();
}

- (void)onBallSize:(UISlider *)sl {
    RMBallSize = sl.value;
    UILabel *lab = [self.view viewWithTag:9001];
    lab.text = [NSString stringWithFormat:@"%.0f", sl.value];
    UILabel *title = [sl.superview viewWithTag:9102];
    title.text = [NSString stringWithFormat:@"悬浮球大小 %.0f", sl.value];
    [self persist];
    RMUpdateBall();
}

- (void)persist {
    NSUserDefaults *d = NSUserDefaults.standardUserDefaults;
    [d setBool:RMAutoPlay forKey:@"rm.auto"];
    [d setBool:RMAutoDemo forKey:@"rm.demo"];
    [d setBool:RMNoBad forKey:@"rm.nobad"];
    [d setBool:RMFreeHold forKey:@"rm.freehold"];
    [d setBool:RMLockHP forKey:@"rm.hp"];
    [d setBool:RMUnlockAllSongs forKey:@"rm.unlock"];
    [d setBool:RMBallVisible forKey:@"rm.ball.show"];
    [d setBool:RMAutoHideInGame forKey:@"rm.ball.auto"];
    [d setFloat:RMBallAlpha forKey:@"rm.ball.alpha"];
    [d setFloat:RMBallSize forKey:@"rm.ball.size"];
}

- (void)refreshStatus {
    if (!gStatusLabel) return;
    gStatusLabel.text = [NSString stringWithFormat:
        @"模式: 反射轮询（不改代码页）   il2cpp: %@\n"
        @"游戏界面: %@   游玩中: %@\n"
        @"音符: %d   选曲池: %d",
        RMIl2CppReady ? @"OK" : @"N/A",
        RMGameReady ? @"已就绪" : @"未就绪",
        RMInLevel ? @"是" : @"否",
        RMLastNoteCount, RMLastLevelIdCount];
}

- (void)onShowLog {
    [self presentViewController:[RMLogViewController new] animated:YES completion:nil];
}

- (void)onBackdrop:(UITapGestureRecognizer *)g {
    CGPoint p = [g locationInView:self.view];
    if (!CGRectContainsPoint(_card.frame, p)) [self onClose];
}

- (void)onClose {
    [gStatusTimer invalidate];
    gStatusTimer = nil;
    if (self.onDismiss) self.onDismiss();
}

- (void)viewDidAppear:(BOOL)animated {
    [super viewDidAppear:animated];
    [gStatusTimer invalidate];
    gStatusTimer = [NSTimer scheduledTimerWithTimeInterval:0.5 target:self
                                                  selector:@selector(refreshStatus) userInfo:nil repeats:YES];
}

@end

// ---------------------------------------------------------------------------
// 日志查看页
// ---------------------------------------------------------------------------
@implementation RMLogViewController {
    UITextView *_text;
}

- (BOOL)shouldAutorotate { return NO; }
- (UIInterfaceOrientationMask)supportedInterfaceOrientations { return UIInterfaceOrientationMaskPortrait; }
- (UIInterfaceOrientation)preferredInterfaceOrientationForPresentation { return UIInterfaceOrientationPortrait; }
- (UIStatusBarStyle)preferredStatusBarStyle { return UIStatusBarStyleLightContent; }

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor colorWithWhite:0.06 alpha:1];
    CGFloat w = self.view.bounds.size.width;
    CGFloat h = self.view.bounds.size.height;

    UILabel *title = [[UILabel alloc] initWithFrame:CGRectMake(20, 48, w - 40, 28)];
    title.text = @"运行日志";
    title.font = [UIFont boldSystemFontOfSize:20];
    title.textColor = UIColor.whiteColor;
    [self.view addSubview:title];

    _text = [[UITextView alloc] initWithFrame:CGRectMake(12, 84, w - 24, h - 200)];
    _text.editable = NO;
    _text.backgroundColor = [UIColor colorWithWhite:1 alpha:0.06];
    _text.layer.cornerRadius = 10;
    _text.textColor = [UIColor colorWithWhite:0.92 alpha:1];
    _text.font = [UIFont fontWithName:@"Menlo" size:10] ?: [UIFont systemFontOfSize:10];
    _text.text = RMLogTail(400);
    [self.view addSubview:_text];

    CGFloat by = h - 104;
    UIButton *clear = [UIButton buttonWithType:UIButtonTypeSystem];
    clear.frame = CGRectMake(12, by, (w - 36) / 3, 42);
    [clear setTitle:@"清空" forState:UIControlStateNormal];
    clear.backgroundColor = [UIColor colorWithWhite:1 alpha:0.10];
    clear.layer.cornerRadius = 10;
    [clear addTarget:self action:@selector(onClear) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:clear];

    UIButton *share = [UIButton buttonWithType:UIButtonTypeSystem];
    share.frame = CGRectMake(24 + (w - 36) / 3, by, (w - 36) / 3, 42);
    [share setTitle:@"分享" forState:UIControlStateNormal];
    share.backgroundColor = [UIColor colorWithWhite:1 alpha:0.10];
    share.layer.cornerRadius = 10;
    [share addTarget:self action:@selector(onShare:) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:share];

    UIButton *close = [UIButton buttonWithType:UIButtonTypeSystem];
    close.frame = CGRectMake(36 + 2 * (w - 36) / 3, by, (w - 36) / 3, 42);
    [close setTitle:@"关闭" forState:UIControlStateNormal];
    close.backgroundColor = [UIColor colorWithWhite:1 alpha:0.10];
    close.layer.cornerRadius = 10;
    [close addTarget:self action:@selector(onClose) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:close];
}

- (void)onClear {
    RMLogClear();
    _text.text = @"(已清空)";
}

- (void)onShare:(UIButton *)sender {
    NSArray *dirs = NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES);
    NSString *path = [dirs.firstObject stringByAppendingPathComponent:@"RizlineMod.log"];
    id item = [NSFileManager.defaultManager fileExistsAtPath:path]
                  ? [NSURL fileURLWithPath:path]
                  : (id)RMLogTail(0);
    UIActivityViewController *vc = [[UIActivityViewController alloc]
        initWithActivityItems:@[item] applicationActivities:nil];
    if (vc.popoverPresentationController) {
        vc.popoverPresentationController.sourceView = sender;
        vc.popoverPresentationController.sourceRect = sender.bounds;
    }
    [self presentViewController:vc animated:YES completion:nil];
}

- (void)onClose {
    [self dismissViewControllerAnimated:YES completion:nil];
}

@end

// ---------------------------------------------------------------------------
// 入口
// ---------------------------------------------------------------------------
static void rm_open_panel(NSInteger tab) {
    dispatch_async(dispatch_get_main_queue(), ^{
        if (gPanelWindow) return;
        UIWindowScene *scene = rm_active_scene();
        CGRect sb = scene ? scene.coordinateSpace.bounds : UIScreen.mainScreen.bounds;
        gPanelWindow = scene ? [[UIWindow alloc] initWithWindowScene:scene]
                             : [[UIWindow alloc] initWithFrame:sb];
        gPanelWindow.frame = sb;
        gPanelWindow.windowLevel = UIWindowLevelAlert + 2;
        gPanelWindow.backgroundColor = [UIColor colorWithWhite:0 alpha:0.55];
        RMSettingsController *vc = [RMSettingsController new];
        vc.initialTab = tab;
        vc.onDismiss = ^{
            gPanelWindow.hidden = YES;
            gPanelWindow = nil;
            RMUpdateBall();
        };
        gPanelWindow.rootViewController = vc;
        gPanelWindow.hidden = NO;
        [UIViewController attemptRotationToDeviceOrientation];
    });
}

// 第一页仅观察宿主窗口的横向手势，不替换 Unity 的按钮或长按事件。
@interface RMPage : UIViewController <UIGestureRecognizerDelegate>
@property(nonatomic,strong) UISwipeGestureRecognizer *swipe;
@property(nonatomic,strong) UILabel *hint;
@property(nonatomic,strong) NSMutableArray<UIButton *> *items;
@end
static UIWindow *rmPageWindow;
static RMPage *rmPage;
static CGRect rmPageFrame(UIWindowScene *s) {
    CGSize size=s.coordinateSpace.bounds.size;
    CGFloat width=MIN(size.width*0.8,size.height*0.39), height=width*0.142;
    return CGRectMake((size.width-width)/2,size.height*0.225-height/2,width,height);
}
static UIImage *rmIcon(NSInteger n) {
    UIGraphicsImageRenderer *r=[[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(32,32)];
    return [r imageWithActions:^(UIGraphicsImageRendererContext *ctx){
        CGContextRef c=ctx.CGContext;
        CGContextSetStrokeColorWithColor(c,UIColor.whiteColor.CGColor);
        CGContextSetLineWidth(c,1.9); CGContextSetLineCap(c,kCGLineCapRound); CGContextSetLineJoin(c,kCGLineJoinRound);
        auto line=[&](CGFloat x,CGFloat y,CGFloat a,CGFloat b){CGContextMoveToPoint(c,x,y);CGContextAddLineToPoint(c,a,b);};
        if(n==0){
            CGContextAddArc(c,16,16,12,0.45,5.93,0);line(27,6,27,12);line(27,12,21,11);
            line(13,10,22,16);CGContextAddLineToPoint(c,13,22);CGContextClosePath(c);
        }else if(n==1){
            CGContextAddArc(c,16,10,6,M_PI,2*M_PI,0);CGContextMoveToPoint(c,16,13);
            CGContextAddCurveToPoint(c,6,3,0,16,9,22);CGContextAddLineToPoint(c,16,28);CGContextAddLineToPoint(c,23,22);
            CGContextAddCurveToPoint(c,32,16,26,3,16,13);line(16,17,16,21);
        }else if(n==2){
            line(16,4,16,21);line(9,14,16,21);CGContextAddLineToPoint(c,23,14);
            line(4,20,4,27);CGContextAddLineToPoint(c,28,27);CGContextAddLineToPoint(c,28,20);
        }else if(n==3){
            for(int x=4;x<=28;x+=24)for(int y=4;y<=28;y+=24){line(x,y,x+(x==4?6:-6),y);line(x,y,x,y+(y==4?6:-6));}
            CGContextAddEllipseInRect(c,CGRectMake(10,17,8,6));line(18,20,18,9);CGContextAddLineToPoint(c,23,11);
        }else{
            for(int j=0;j<3;j++){int x=9+(j*11)%16,y=7+j*9;line(3,y,x-3,y);line(x+3,y,29,y);CGContextAddEllipseInRect(c,CGRectMake(x-3,y-3,6,6));}
        }
        CGContextStrokePath(c);
    }];
}
@implementation RMPage
- (BOOL)gestureRecognizerShouldBegin:(UIGestureRecognizer *)g {
    return g!=self.swipe || CGRectContainsPoint(CGRectInset(rmPageWindow.frame,0,-8),[g locationInView:g.view]);
}
- (BOOL)gestureRecognizer:(UIGestureRecognizer *)g shouldRecognizeSimultaneouslyWithGestureRecognizer:(UIGestureRecognizer *)other {return YES;}
- (void)viewDidLoad {
    [super viewDidLoad];self.view.backgroundColor=UIColor.whiteColor;self.view.clipsToBounds=YES;
    self.items=[NSMutableArray array];
    NSArray *names=@[@"自动游玩",@"锁血",@"资源管理",@"专注模式",@"Mod 设置"];
    for(int i=0;i<5;i++){
        UIButton *b=[UIButton buttonWithType:UIButtonTypeCustom];b.tag=i;b.accessibilityLabel=names[i];
        [b setImage:rmIcon(i) forState:UIControlStateNormal];b.imageView.contentMode=UIViewContentModeScaleAspectFit;
        [b addTarget:self action:@selector(tap:) forControlEvents:UIControlEventTouchUpInside];
        [b addGestureRecognizer:[[UILongPressGestureRecognizer alloc] initWithTarget:self action:@selector(hold:)]];
        [self.view addSubview:b];[self.items addObject:b];
    }
    self.hint=[UILabel new];self.hint.font=[UIFont systemFontOfSize:13];self.hint.textColor=UIColor.darkGrayColor;self.hint.adjustsFontSizeToFitWidth=YES;
    [self.view addSubview:self.hint];
    UISwipeGestureRecognizer *right=[[UISwipeGestureRecognizer alloc] initWithTarget:self action:@selector(back:)];
    right.direction=UISwipeGestureRecognizerDirectionRight;[self.view addGestureRecognizer:right];
}
- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];CGFloat w=self.view.bounds.size.width,h=self.view.bounds.size.height,d=h*0.81;
    self.view.layer.cornerRadius=h/2;
    for(UIButton *b in self.items){
        b.frame=CGRectMake((b.tag+0.5)*w/5-d/2,(h-d)/2,d,d);b.layer.cornerRadius=d/2;
        CGFloat p=d*0.15;b.imageEdgeInsets=UIEdgeInsetsMake(p,p,p,p);
    }
    self.hint.frame=CGRectMake(w/5,0,w*0.75,h);
}
- (void)refresh {
    for(UIButton *b in self.items){
        BOOL on=(b.tag==0&&RMAutoPlay)||(b.tag==1&&RMLockHP)||(b.tag==3&&[NSUserDefaults.standardUserDefaults boolForKey:@"rm.focus"]);
        b.backgroundColor=on?[UIColor colorWithRed:0.12 green:0.77 blue:0.89 alpha:1]:[UIColor colorWithWhite:0.78 alpha:1];
    }
}
- (void)hold:(UILongPressGestureRecognizer *)g {
    if(g.state==UIGestureRecognizerStateBegan){
        for(UIButton *b in self.items)b.hidden=b!=g.view;
        self.hint.text=@[@"自动游玩 · 自动完成谱面",@"锁血 · 保持生命值",@"资源管理 · 打开资源页",@"专注模式 · 隐藏上方计量与连击",@"Mod 设置 · 打开完整设置"][g.view.tag];
        [UIView animateWithDuration:0.15 animations:^{g.view.center=self.items.firstObject.center;}];
    }else if(g.state!=UIGestureRecognizerStateChanged){
        self.hint.text=nil;for(UIButton *b in self.items)b.hidden=NO;[self.view setNeedsLayout];
    }
}
- (void)tap:(UIButton *)b {
    NSUserDefaults *d=NSUserDefaults.standardUserDefaults;
    switch(b.tag){
        case 0: RMAutoPlay=!RMAutoPlay;[d setBool:RMAutoPlay forKey:@"rm.auto"];break;
        case 1: RMLockHP=!RMLockHP;[d setBool:RMLockHP forKey:@"rm.hp"];break;
        case 3: [d setBool:![d boolForKey:@"rm.focus"] forKey:@"rm.focus"];break;
        default:rm_open_panel(b.tag==2?1:0);return;
    }
    [self refresh];
}
- (void)show:(id)sender {
    [self refresh];rmPageWindow.hidden=NO;
    CATransition *a=[CATransition animation];a.type=kCATransitionPush;a.subtype=kCATransitionFromRight;a.duration=0.18;[self.view.layer addAnimation:a forKey:@"page"];
}
- (void)back:(id)sender {rmPageWindow.hidden=YES;}
@end
void RMModsVisible(bool expanded) {
    if(!expanded){
        if(rmPage){[rmPage.swipe.view removeGestureRecognizer:rmPage.swipe];rmPageWindow.hidden=YES;rmPageWindow=nil;rmPage=nil;}
        return;
    }
    UIWindowScene *s=rm_active_scene();if(!s)return;
    if(!rmPage){
        UIWindow *host=nil;
        for(UIWindow *w in s.windows)if(!w.hidden&&w.windowLevel==UIWindowLevelNormal&&w.rootViewController){host=w;if(w.isKeyWindow)break;}
        if(!host)return;
        rmPage=[RMPage new];rmPageWindow=[[UIWindow alloc] initWithWindowScene:s];rmPageWindow.windowLevel=UIWindowLevelAlert;
        rmPageWindow.backgroundColor=UIColor.clearColor;rmPageWindow.frame=rmPageFrame(s);rmPageWindow.rootViewController=rmPage;[rmPage loadViewIfNeeded];
        rmPage.swipe=[[UISwipeGestureRecognizer alloc] initWithTarget:rmPage action:@selector(show:)];rmPage.swipe.direction=UISwipeGestureRecognizerDirectionLeft;
        rmPage.swipe.delegate=rmPage;rmPage.swipe.cancelsTouchesInView=NO;[host addGestureRecognizer:rmPage.swipe];
    }
    if(!CGRectEqualToRect(rmPageWindow.frame,rmPageFrame(s)))rmPageWindow.frame=rmPageFrame(s);
    if(!rmPageWindow.hidden)[rmPage refresh];
}

static int gBallMode = -1;   // -1 未渲染, 0 隐藏, 1 悬浮球, 2 边缘小点

@interface RMBallTicker : NSObject
+ (instancetype)shared;
@end

static BOOL rm_in_gameplay(void) {
    return (CFAbsoluteTimeGetCurrent() - RMLastGameplayTick) < 2.0;
}

static int rm_desired_ball_mode(void) {
    // 游玩中：有悬浮球权限时缩成右缘小圆点，避免挡住判定线
    if (rm_in_gameplay() || RMInLevel) {
        if (!RMBallVisible) return 0;
        return RMAutoHideInGame ? 2 : 1;
    }
    return RMBallVisible ? 1 : 0;
}

void RMUpdateBall(void) {
    dispatch_async(dispatch_get_main_queue(), ^{
        if (!gBallWindow) return;
        UIView *host = gBallWindow.rootViewController.view;
        for (UIView *v in host.subviews) [v removeFromSuperview];
        host.backgroundColor = UIColor.clearColor;

        int mode = rm_desired_ball_mode();
        gBallMode = mode;
        if (mode == 0) {
            gBallWindow.hidden = YES;
            return;
        }

        UIWindowScene *scene = rm_active_scene();
        CGRect sb = scene ? scene.coordinateSpace.bounds : UIScreen.mainScreen.bounds;
        if (mode == 1) {
            CGFloat side = MAX(40.0f, MIN(96.0f, RMBallSize));
            NSUserDefaults *d = NSUserDefaults.standardUserDefaults;
            CGFloat x = [d objectForKey:@"rm.ball.x"] ? [d floatForKey:@"rm.ball.x"] : 24;
            CGFloat y = [d objectForKey:@"rm.ball.y"] ? [d floatForKey:@"rm.ball.y"] : 64;
            x = MAX(0, MIN(sb.size.width - side, x));
            y = MAX(24, MIN(sb.size.height - side - 24, y));
            gBallWindow.frame = CGRectMake(x, y, side, side);
            RMBallView *ball = [[RMBallView alloc] initWithFrame:CGRectMake(0, 0, side, side)];
            ball.alpha = MAX(0.2f, MIN(1.0f, RMBallAlpha));
            [host addSubview:ball];
        } else {
            CGFloat side = 52;
            NSUserDefaults *d = NSUserDefaults.standardUserDefaults;
            CGFloat cy = [d objectForKey:@"rm.ball.dotY"] ? [d floatForKey:@"rm.ball.dotY"]
                                                          : sb.size.height / 2 - side / 2;
            cy = MAX(60, MIN(sb.size.height - side - 60, cy));
            gBallWindow.frame = CGRectMake(sb.size.width - side + 14, cy, side, side);
            RMGameDotView *dot = [[RMGameDotView alloc] initWithFrame:CGRectMake(0, 0, side, side)];
            [host addSubview:dot];
        }
        gBallWindow.hidden = NO;
    });
}

// 游玩时自动收起悬浮球 / 小点，避免误触；屏幕旋转后重新布局
static void rm_ball_tick(void) {
    if (!gBallWindow) return;
    static CGSize lastSize = {0, 0};
    UIWindowScene *scene = rm_active_scene();
    CGSize now = scene ? scene.coordinateSpace.bounds.size : UIScreen.mainScreen.bounds.size;
    BOOL sizeChanged = !CGSizeEqualToSize(now, lastSize);
    if (sizeChanged) lastSize = now;
    if (sizeChanged || gBallMode != rm_desired_ball_mode()) RMUpdateBall();
}

void RMShowOverlay(void) {
    dispatch_async(dispatch_get_main_queue(), ^{
        static BOOL timerStarted = NO;
        UIWindowScene *scene = rm_active_scene();
        if (!scene) {
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.0 * NSEC_PER_SEC)),
                           dispatch_get_main_queue(), ^{ RMShowOverlay(); });
            return;
        }
        if (!gBallWindow) {
            gBallWindow = [[UIWindow alloc] initWithWindowScene:scene];
            gBallWindow.windowLevel = UIWindowLevelAlert + 1;
            gBallWindow.backgroundColor = UIColor.clearColor;
            UIViewController *root = [UIViewController new];
            root.view.backgroundColor = UIColor.clearColor;
            gBallWindow.rootViewController = root;
            RMLog(@"悬浮球已创建");
        }
        RMUpdateBall();
        if (!timerStarted) {
            timerStarted = YES;
            [NSTimer scheduledTimerWithTimeInterval:1.0 target:[RMBallTicker shared]
                                           selector:@selector(tick) userInfo:nil repeats:YES];
        }
    });
}

@implementation RMBallTicker
+ (instancetype)shared {
    static RMBallTicker *t = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ t = [RMBallTicker new]; });
    return t;
}
- (void)tick { rm_ball_tick(); }
@end
