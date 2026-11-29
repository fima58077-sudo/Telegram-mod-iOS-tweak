#import "TWKSettings.h"
#import "TWKConfig.h"
#import "TWKTheme.h"
#import "TWKFeatures.h"
#import "TWKTools.h"
#import "TWKCore.h"

static NSString *const kRefresh = @"TWKRefreshUI";

#pragma mark - Переключатель Material You

@interface TWKToggle : UIControl
@property (nonatomic, assign) BOOL on;
- (void)setOn:(BOOL)on animated:(BOOL)animated;
@end

@implementation TWKToggle {
    UIView *_track;
    UIView *_thumb;
}

- (instancetype)initWithFrame:(CGRect)f {
    self = [super initWithFrame:CGRectMake(0, 0, 52, 32)];
    if (self) {
        _track = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 52, 32)];
        _track.layer.cornerRadius = 16;
        _track.userInteractionEnabled = NO;
        [self addSubview:_track];
        _thumb = [UIView new];
        _thumb.userInteractionEnabled = NO;
        [self addSubview:_thumb];
        [self addTarget:self action:@selector(tapped) forControlEvents:UIControlEventTouchUpInside];
        [self apply:NO];
    }
    return self;
}

- (CGSize)intrinsicContentSize { return CGSizeMake(52, 32); }

- (void)tapped {
    [self setOn:!_on animated:YES];
    [self sendActionsForControlEvents:UIControlEventValueChanged];
}

- (void)setOn:(BOOL)on { [self setOn:on animated:NO]; }

- (void)setOn:(BOOL)on animated:(BOOL)animated {
    _on = on;
    [self apply:animated];
}

- (void)apply:(BOOL)animated {
    void (^change)(void) = ^{
        if (self->_on) {
            self->_track.backgroundColor = TWKPrimary();
            self->_track.layer.borderWidth = 0;
            self->_thumb.frame = CGRectMake(24, 4, 24, 24);
            self->_thumb.layer.cornerRadius = 12;
            self->_thumb.backgroundColor = TWKOnPrimary();
        } else {
            self->_track.backgroundColor = TWKDyn(0xE6E0E9, 0x36343B);
            self->_track.layer.borderWidth = 2;
            self->_track.layer.borderColor = TWKOnVar().CGColor;
            self->_thumb.frame = CGRectMake(8, 8, 16, 16);
            self->_thumb.layer.cornerRadius = 8;
            self->_thumb.backgroundColor = TWKOnVar();
        }
    };
    if (animated) {
        [UIView animateWithDuration:0.28 delay:0 usingSpringWithDamping:0.75 initialSpringVelocity:0.6 options:0 animations:change completion:nil];
    } else {
        change();
    }
}

- (void)traitCollectionDidChange:(UITraitCollection *)prev {
    [super traitCollectionDidChange:prev];
    [self apply:NO];
}
@end

#pragma mark - Вспомогательное

static UILabel *TWKLbl(NSString *t, CGFloat sz, UIFontWeight w, UIColor *c) {
    UILabel *l = [UILabel new];
    l.text = t;
    l.font = [UIFont systemFontOfSize:sz weight:w];
    l.textColor = c;
    l.numberOfLines = 0;
    return l;
}

static UIButton *TWKBtn(NSString *t, BOOL filled, id target, SEL sel) {
    UIButton *b = [UIButton buttonWithType:UIButtonTypeSystem];
    [b setTitle:t forState:UIControlStateNormal];
    b.titleLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightSemibold];
    b.titleLabel.adjustsFontSizeToFitWidth = YES;
    b.titleLabel.minimumScaleFactor = 0.8;
    b.layer.cornerRadius = 22;
    b.backgroundColor = filled ? TWKPrimary() : TWKContainer();
    [b setTitleColor:(filled ? TWKOnPrimary() : TWKOnContainer()) forState:UIControlStateNormal];
    [b.heightAnchor constraintEqualToConstant:44].active = YES;
    [b addTarget:target action:sel forControlEvents:UIControlEventTouchUpInside];
    return b;
}

static UIStackView *TWKStk(UILayoutConstraintAxis axis, CGFloat spacing) {
    UIStackView *s = [UIStackView new];
    s.axis = axis;
    s.spacing = spacing;
    return s;
}

static void TWKStyleNav(UINavigationController *nav) {
    if (!nav) return;
    nav.overrideUserInterfaceStyle = TWKInterfaceStyle();
    UINavigationBarAppearance *a = [UINavigationBarAppearance new];
    [a configureWithOpaqueBackground];
    a.backgroundColor = TWKBg();
    a.shadowColor = [UIColor clearColor];
    a.titleTextAttributes = @{NSForegroundColorAttributeName: TWKOnSurface()};
    a.largeTitleTextAttributes = @{NSForegroundColorAttributeName: TWKOnSurface(), NSFontAttributeName: [UIFont systemFontOfSize:32 weight:UIFontWeightBold]};
    nav.navigationBar.standardAppearance = a;
    nav.navigationBar.scrollEdgeAppearance = a;
    nav.navigationBar.tintColor = TWKPrimary();
}

static void TWKAlert(UIViewController *host, NSString *title, NSString *msg) {
    UIAlertController *a = [UIAlertController alertControllerWithTitle:title message:msg preferredStyle:UIAlertControllerStyleAlert];
    [a addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDefault handler:nil]];
    [host presentViewController:a animated:YES completion:nil];
}

static void TWKConfirm(UIViewController *host, NSString *title, NSString *msg, NSString *action, void (^go)(void)) {
    UIAlertController *a = [UIAlertController alertControllerWithTitle:title message:msg preferredStyle:UIAlertControllerStyleAlert];
    [a addAction:[UIAlertAction actionWithTitle:@"Отмена" style:UIAlertActionStyleCancel handler:nil]];
    [a addAction:[UIAlertAction actionWithTitle:action style:UIAlertActionStyleDestructive handler:^(UIAlertAction *x) { go(); }]];
    [host presentViewController:a animated:YES completion:nil];
}

static void TWKRefreshAll(void) {
    [[NSNotificationCenter defaultCenter] postNotificationName:kRefresh object:nil];
}

static NSArray *TWKFavs(void) {
    id f = TWKObj(@"fav");
    return [f isKindOfClass:[NSArray class]] ? f : @[];
}

static void TWKToggleFav(NSString *t) {
    NSMutableArray *a = [TWKFavs() mutableCopy];
    if ([a containsObject:t]) [a removeObject:t]; else [a addObject:t];
    TWKSetObj(@"fav", a);
}

#pragma mark - Модель настроек

typedef NS_ENUM(NSInteger, TWKKind) { TWKKSwitch, TWKKChoice, TWKKButton, TWKKLink, TWKKNote, TWKKPlan, TWKKSection };

@interface TWKItem : NSObject
@property (nonatomic, copy) NSString *cat, *title, *sub, *key, *kw, *fids;
@property (nonatomic) TWKKind kind;
@property (nonatomic) BOOL def;
@property (nonatomic) NSInteger fid;
@property (nonatomic, copy) NSArray<NSDictionary *> *choices;
@property (nonatomic, copy) NSString *(^valueText)(void);
@property (nonatomic, copy) void (^action)(UIViewController *host);
@end
@implementation TWKItem
@end

static UIViewController *TWKAppearancePage(void);
static UIViewController *TWKThemesPage(void);
static UIViewController *TWKClassPage(void);
static UIViewController *TWKTextPage(NSString *title, NSString *(^provider)(void));

static TWKItem *TWKMk(TWKKind k, NSString *cat, NSString *fids, NSString *title, NSString *sub, NSString *key) {
    TWKItem *i = [TWKItem new];
    i.kind = k;
    i.cat = cat;
    i.fids = fids;
    i.title = title;
    i.key = key;
    NSString *tail = fids.length ? [NSString stringWithFormat:@"№%@", fids] : nil;
    if (sub.length && tail) i.sub = [NSString stringWithFormat:@"%@ · %@", sub, tail];
    else i.sub = sub.length ? sub : tail;
    i.kw = (k == TWKKNote || k == TWKKSection) ? @"" : [NSString stringWithFormat:@"%@ %@ %@", title, sub ?: @"", cat];
    return i;
}

static TWKItem *TWKSection(NSString *t) {
    TWKItem *i = [TWKItem new];
    i.kind = TWKKSection;
    i.title = t;
    return i;
}

static NSArray<NSString *> *TWKCategoryKeys(NSString *cat) {
    NSMutableArray *k = [NSMutableArray array];
    if ([cat isEqualToString:@"Оформление"]) [k addObjectsFromArray:@[@"accent", @"accent_hex", @"ui_mode", @"radius"]];
    if ([cat isEqualToString:@"Приватность и безопасность"]) [k addObjectsFromArray:@[@"lock", @"privacy_cover"]];
    if ([cat isEqualToString:@"Дополнительно"]) [k addObject:@"view_mode"];
    return k;
}

static NSArray<TWKItem *> *TWKControlItems(void) {
    NSMutableArray *a = [NSMutableArray array];
    TWKItem *i;
    NSString *look = @"Оформление", *priv = @"Приватность и безопасность", *tools = @"Инструменты", *extra = @"Дополнительно";

    i = TWKMk(TWKKLink, look, @"1,2,3,5,6,7,8,20", @"Material You: оформление", @"Акцент, HEX, режим темы, скругление, предпросмотр. Пока действует в интерфейсе твика", nil);
    i.valueText = ^NSString *{ return [@"#" stringByAppendingString:TWKHexString(TWKPrimaryHex())]; };
    i.action = ^(UIViewController *h) { [h.navigationController pushViewController:TWKAppearancePage() animated:YES]; };
    [a addObject:i];

    i = TWKMk(TWKKSwitch, priv, @"103,104", @"Блокировка настроек твика", @"Пароль или Touch ID устройства перед открытием настроек", @"lock");
    [a addObject:i];
    i = TWKMk(TWKKSwitch, priv, @"109", @"Закрывать экран в переключателе приложений", @"Показывать заглушку вместо Telegram, когда приложение неактивно", @"privacy_cover");
    [a addObject:i];
    i = TWKMk(TWKKLink, priv, @"112,113,114,115", @"Разрешения Telegram", @"Камера, микрофон, фотографии: только просмотр статусов", nil);
    i.valueText = ^NSString *{ return @""; };
    i.action = ^(UIViewController *h) { [h.navigationController pushViewController:TWKTextPage(@"Разрешения", ^NSString *{ return TWKPermissionsText(); }) animated:YES]; };
    [a addObject:i];
    i = TWKMk(TWKKButton, priv, @"111,116,117", @"Очистить данные твика", @"Журнал, история изменений и резервная копия (с подтверждением)", nil);
    i.action = ^(UIViewController *h) {
        TWKConfirm(h, @"Очистить данные твика?", @"Будут удалены журнал, история изменений и файл резервной копии. Настройки останутся.", @"Очистить", ^{
            TWKClearTemp();
            TWKAlert(h, @"Готово", @"Временные данные твика удалены.");
        });
    };
    [a addObject:i];
    i = TWKMk(TWKKButton, priv, @"119", @"Экспорт настроек", @"Скопировать все настройки в буфер обмена (JSON)", nil);
    i.action = ^(UIViewController *h) {
        NSData *d = [NSJSONSerialization dataWithJSONObject:TWKExportAll() options:NSJSONWritingPrettyPrinted | NSJSONWritingSortedKeys error:nil];
        NSString *s = d ? [[NSString alloc] initWithData:d encoding:NSUTF8StringEncoding] : @"{}";
        [UIPasteboard generalPasteboard].string = s;
        TWKLog(@"Экспорт настроек (%lu символов)", (unsigned long)s.length);
        TWKAlert(h, @"Экспорт настроек", [NSString stringWithFormat:@"Настройки скопированы в буфер обмена (%lu символов).", (unsigned long)s.length]);
    };
    [a addObject:i];
    i = TWKMk(TWKKButton, priv, @"120", @"Импорт настроек", @"Взять настройки из буфера обмена (с подтверждением)", nil);
    i.action = ^(UIViewController *h) {
        NSString *s = [UIPasteboard generalPasteboard].string;
        NSData *d = [s dataUsingEncoding:NSUTF8StringEncoding];
        id obj = d ? [NSJSONSerialization JSONObjectWithData:d options:0 error:nil] : nil;
        if (![obj isKindOfClass:[NSDictionary class]]) {
            TWKAlert(h, @"Импорт настроек", @"В буфере обмена нет настроек твика. Сначала сделай экспорт.");
            return;
        }
        TWKConfirm(h, @"Импортировать настройки?", [NSString stringWithFormat:@"Будет записано параметров: %lu.", (unsigned long)[(NSDictionary *)obj count]], @"Импортировать", ^{
            NSInteger n = TWKImportAll(obj);
            TWKRefreshAll();
            TWKAlert(h, @"Готово", [NSString stringWithFormat:@"Импортировано параметров: %ld.", (long)n]);
        });
    };
    [a addObject:i];

    i = TWKMk(TWKKNote, tools, @"121,122", @"", @"Поиск по функциям: поле на главной странице. Избранное: звёздочка справа у настройки.", nil);
    [a addObject:i];
    i = TWKMk(TWKKNote, tools, @"125", @"", @"Сброс категории: кнопка внизу страницы каждой категории.", nil);
    [a addObject:i];
    i = TWKMk(TWKKLink, tools, @"123,124", @"История изменений", @"Что и когда менялось в настройках", nil);
    i.valueText = ^NSString *{ return @""; };
    i.action = ^(UIViewController *h) {
        [h.navigationController pushViewController:TWKTextPage(@"История изменений", ^NSString *{
            NSMutableString *s = [NSMutableString string];
            NSDateFormatter *df = [NSDateFormatter new];
            df.dateFormat = @"yyyy-MM-dd HH:mm:ss";
            for (NSDictionary *e in [TWKHistory() reverseObjectEnumerator]) {
                [s appendFormat:@"%@  %@ = %@\n", [df stringFromDate:[NSDate dateWithTimeIntervalSince1970:[e[@"t"] doubleValue]]], e[@"k"], e[@"v"]];
            }
            return s.length ? [s copy] : @"Изменений пока нет.";
        }) animated:YES];
    };
    [a addObject:i];
    i = TWKMk(TWKKLink, tools, @"127,128,129,130", @"Темы", @"Сохранить, переключить, экспортировать и импортировать темы", nil);
    i.valueText = ^NSString *{ return [NSString stringWithFormat:@"%lu", (unsigned long)[(NSArray *)(TWKObj(@"themes") ?: @[]) count]]; };
    i.action = ^(UIViewController *h) { [h.navigationController pushViewController:TWKThemesPage() animated:YES]; };
    [a addObject:i];
    i = TWKMk(TWKKButton, tools, @"131", @"Создать резервную копию", @"Сохранить настройки в файл в папке Documents Telegram", nil);
    i.action = ^(UIViewController *h) {
        NSData *d = [NSJSONSerialization dataWithJSONObject:TWKExportAll() options:NSJSONWritingPrettyPrinted | NSJSONWritingSortedKeys error:nil];
        BOOL ok = d && [d writeToFile:TWKBackupPath() atomically:YES];
        TWKLog(@"Резервная копия: %@", ok ? @"создана" : @"ошибка записи");
        TWKAlert(h, ok ? @"Копия создана" : @"Ошибка", ok ? TWKBackupPath() : @"Не удалось записать файл.");
    };
    [a addObject:i];
    i = TWKMk(TWKKButton, tools, @"132", @"Восстановить из резервной копии", @"Вернуть настройки из файла (с подтверждением)", nil);
    i.action = ^(UIViewController *h) {
        NSData *d = [NSData dataWithContentsOfFile:TWKBackupPath()];
        id obj = d ? [NSJSONSerialization JSONObjectWithData:d options:0 error:nil] : nil;
        if (![obj isKindOfClass:[NSDictionary class]]) {
            TWKAlert(h, @"Восстановление", @"Резервная копия не найдена.");
            return;
        }
        TWKConfirm(h, @"Восстановить настройки?", @"Текущие настройки будут заменены данными из копии.", @"Восстановить", ^{
            TWKImportAll(obj);
            TWKRefreshAll();
            TWKAlert(h, @"Готово", @"Настройки восстановлены.");
        });
    };
    [a addObject:i];
    i = TWKMk(TWKKButton, tools, @"133", @"Диагностика экрана", @"Скопировать иерархию элементов экрана Telegram под настройками", nil);
    i.action = ^(UIViewController *h) {
        NSString *dump = TWKHierarchyDump();
        [UIPasteboard generalPasteboard].string = dump;
        TWKLog(@"Диагностика экрана (%lu символов)", (unsigned long)dump.length);
        TWKAlert(h, @"Скопировано", [NSString stringWithFormat:@"Описание экрана скопировано (%lu символов). Строки node= показывают реальные классы Telegram.", (unsigned long)dump.length]);
    };
    [a addObject:i];
    i = TWKMk(TWKKLink, tools, @"134", @"Браузер классов", @"Поиск классов в процессе Telegram по части названия", nil);
    i.valueText = ^NSString *{ return @""; };
    i.action = ^(UIViewController *h) { [h.navigationController pushViewController:TWKClassPage() animated:YES]; };
    [a addObject:i];
    i = TWKMk(TWKKLink, tools, @"135,136,137", @"Версии", @"Telegram, iOS и твик", nil);
    i.valueText = ^NSString *{ return TWK_VERSION; };
    i.action = ^(UIViewController *h) { [h.navigationController pushViewController:TWKTextPage(@"Версии", ^NSString *{ return TWKVersionText(); }) animated:YES]; };
    [a addObject:i];
    i = TWKMk(TWKKLink, tools, @"138", @"Состояние функций", @"Все 150 функций и их статус", nil);
    i.valueText = ^NSString *{ return @""; };
    i.action = ^(UIViewController *h) { [h.navigationController pushViewController:TWKTextPage(@"Состояние функций", ^NSString *{ return TWKStatusText(); }) animated:YES]; };
    [a addObject:i];
    i = TWKMk(TWKKLink, tools, @"139", @"Журнал ошибок", @"События твика с временем", nil);
    i.valueText = ^NSString *{ return @""; };
    i.action = ^(UIViewController *h) {
        [h.navigationController pushViewController:TWKTextPage(@"Журнал", ^NSString *{
            NSArray *l = TWKLogLines();
            if (!l.count) return @"Журнал пуст.";
            NSMutableString *s = [NSMutableString string];
            for (NSString *e in [l reverseObjectEnumerator]) [s appendFormat:@"%@\n", e];
            return [s copy];
        }) animated:YES];
    };
    [a addObject:i];
    i = TWKMk(TWKKButton, tools, @"140", @"Скопировать диагностический отчёт", @"Версии, разрешения, журнал и текущий экран", nil);
    i.action = ^(UIViewController *h) {
        NSString *r = TWKReportText();
        [UIPasteboard generalPasteboard].string = r;
        TWKAlert(h, @"Скопировано", [NSString stringWithFormat:@"Отчёт скопирован (%lu символов).", (unsigned long)r.length]);
    };
    [a addObject:i];
    i = TWKMk(TWKKButton, tools, @"118,126", @"Сбросить все настройки", @"Вернуть твик к начальному состоянию (с подтверждением)", nil);
    i.action = ^(UIViewController *h) {
        TWKConfirm(h, @"Сбросить все настройки?", @"Все параметры твика, темы и избранное будут удалены. Журнал сохранится.", @"Сбросить", ^{
            TWKResetAll();
            TWKRefreshAll();
            TWKAlert(h, @"Готово", @"Настройки сброшены.");
        });
    };
    [a addObject:i];

    i = TWKMk(TWKKChoice, extra, @"147,148", @"Режим интерфейса настроек", @"Минималистичный скрывает план функций и пустые категории", @"view_mode");
    i.choices = @[@{@"t": @"Расширенный", @"v": @0}, @{@"t": @"Минималистичный", @"v": @1}];
    [a addObject:i];
    i = TWKMk(TWKKLink, extra, @"149", @"Что нового", @"Изменения версии", nil);
    i.valueText = ^NSString *{ return @""; };
    i.action = ^(UIViewController *h) {
        [h.navigationController pushViewController:TWKTextPage(@"Что нового", ^NSString *{
            return @"Версия 0.1.0\n\n• Каркас твика и открытие настроек жестом: три пальца, удержание\n• Настройки в стиле Material You: категории, поиск, избранное, сброс по категориям\n• Оформление интерфейса твика: акцент, HEX, режим темы, скругление, предпросмотр\n• Темы: сохранение, переключение, экспорт и импорт\n• Приватность: блокировка настроек, закрытие экрана в переключателе приложений, просмотр разрешений\n• Инструменты: диагностика экрана, браузер классов, журнал, отчёт\n• Экспорт, импорт и резервные копии настроек\n\nДальше: функции для чатов, сообщений и медиа добавляются группами после диагностики Telegram.";
        }) animated:YES];
    };
    [a addObject:i];
    i = TWKMk(TWKKLink, extra, @"150", @"О проекте", @"Что это и как хранятся данные", nil);
    i.valueText = ^NSString *{ return @""; };
    i.action = ^(UIViewController *h) {
        [h.navigationController pushViewController:TWKTextPage(@"О проекте", ^NSString *{
            return [NSString stringWithFormat:@"Telegram Tweak (рабочее название)\nВерсия %@\n\nТвик внедряется в оригинальный Telegram и не заменяет его.\n\nДанные: все настройки хранятся только на устройстве. Твик ничего не отправляет в сеть, не читает сообщения, пароли и коды входа и не меняет системные разрешения.\n\nПроект в разработке: функции добавляются небольшими группами, статус каждой виден в разделе «Состояние функций».", TWK_VERSION];
        }) animated:YES];
    };
    [a addObject:i];
    return a;
}

static NSArray<TWKItem *> *TWKAllItems(void) {
    NSArray *controls = TWKControlItems();
    NSMutableSet *covered = [NSMutableSet set];
    for (TWKItem *i in controls) {
        for (NSString *p in [i.fids componentsSeparatedByString:@","]) {
            if (p.length) [covered addObject:@([p integerValue])];
        }
    }
    NSMutableArray *all = [controls mutableCopy];
    for (NSInteger fid = 1; fid <= 150; fid++) {
        if ([covered containsObject:@(fid)]) continue;
        TWKItem *i = [TWKItem new];
        i.kind = TWKKPlan;
        i.fid = fid;
        i.cat = TWKCategoryForFid(fid);
        i.title = TWKFeatureTitle(fid);
        i.sub = [NSString stringWithFormat:@"Запланировано · №%ld", (long)fid];
        i.kw = [NSString stringWithFormat:@"%@ %@", i.title, i.cat];
        [all addObject:i];
    }
    return all;
}

static NSArray<NSDictionary *> *TWKCatCards(BOOL minimal) {
    NSArray *emoji = @[@"🎨", @"💬", @"✉️", @"🖼", @"🧭", @"🔒", @"🛠", @"✨"];
    NSArray *names = TWKCategoryNames();
    NSArray *all = TWKAllItems();
    NSMutableArray *out = [NSMutableArray array];
    for (NSUInteger n = 0; n < names.count; n++) {
        NSInteger have = 0, plan = 0;
        for (TWKItem *i in all) {
            if (![i.cat isEqualToString:names[n]]) continue;
            if (i.kind == TWKKPlan) plan++;
            else if (i.kind != TWKKNote) have++;
        }
        if (minimal && have == 0) continue;
        NSString *d = minimal ? [NSString stringWithFormat:@"Доступно: %ld", (long)have] : [NSString stringWithFormat:@"Доступно: %ld · В плане: %ld", (long)have, (long)plan];
        [out addObject:@{@"n": names[n], @"e": emoji[n], @"d": d}];
    }
    return out;
}

static NSString *TWKChoiceText(TWKItem *it) {
    NSInteger cur = TWKInt(it.key, 0);
    for (NSDictionary *d in it.choices) if ([d[@"v"] integerValue] == cur) return d[@"t"];
    return [NSString stringWithFormat:@"%ld", (long)cur];
}

#pragma mark - Ячейки

@interface TWKItemCell : UITableViewCell
@property (nonatomic, strong) TWKItem *item;
@property (nonatomic, copy) void (^onStar)(void);
- (void)configure:(TWKItem *)it showCat:(BOOL)showCat;
@end

@implementation TWKItemCell {
    UIView *_card;
    UILabel *_t, *_s, *_v, *_ch;
    TWKToggle *_tg;
    UIButton *_star;
}

- (instancetype)initWithStyle:(UITableViewCellStyle)st reuseIdentifier:(NSString *)rid {
    self = [super initWithStyle:st reuseIdentifier:rid];
    if (self) {
        self.backgroundColor = [UIColor clearColor];
        self.selectionStyle = UITableViewCellSelectionStyleNone;
        _card = [UIView new];
        _card.translatesAutoresizingMaskIntoConstraints = NO;
        [self.contentView addSubview:_card];
        _t = TWKLbl(@"", 16, UIFontWeightSemibold, TWKOnSurface());
        _s = TWKLbl(@"", 12, UIFontWeightRegular, TWKOnVar());
        _v = TWKLbl(@"", 14, UIFontWeightMedium, TWKPrimary());
        _v.numberOfLines = 1;
        [_v setContentCompressionResistancePriority:UILayoutPriorityRequired forAxis:UILayoutConstraintAxisHorizontal];
        _ch = TWKLbl(@"›", 22, UIFontWeightMedium, TWKOnVar());
        _tg = [TWKToggle new];
        [_tg setContentHuggingPriority:UILayoutPriorityRequired forAxis:UILayoutConstraintAxisHorizontal];
        [_tg addTarget:self action:@selector(toggled) forControlEvents:UIControlEventValueChanged];
        _star = [UIButton buttonWithType:UIButtonTypeSystem];
        _star.titleLabel.font = [UIFont systemFontOfSize:20];
        [_star.widthAnchor constraintEqualToConstant:30].active = YES;
        [_star addTarget:self action:@selector(starTapped) forControlEvents:UIControlEventTouchUpInside];

        UIStackView *text = TWKStk(UILayoutConstraintAxisVertical, 2);
        [text addArrangedSubview:_t];
        [text addArrangedSubview:_s];
        UIStackView *row = TWKStk(UILayoutConstraintAxisHorizontal, 8);
        row.alignment = UIStackViewAlignmentCenter;
        row.translatesAutoresizingMaskIntoConstraints = NO;
        [row addArrangedSubview:text];
        [row addArrangedSubview:_v];
        [row addArrangedSubview:_ch];
        [row addArrangedSubview:_tg];
        [row addArrangedSubview:_star];
        [_card addSubview:row];
        [NSLayoutConstraint activateConstraints:@[
            [_card.topAnchor constraintEqualToAnchor:self.contentView.topAnchor constant:4],
            [_card.bottomAnchor constraintEqualToAnchor:self.contentView.bottomAnchor constant:-4],
            [_card.leadingAnchor constraintEqualToAnchor:self.contentView.leadingAnchor constant:14],
            [_card.trailingAnchor constraintEqualToAnchor:self.contentView.trailingAnchor constant:-14],
            [row.topAnchor constraintEqualToAnchor:_card.topAnchor constant:14],
            [row.bottomAnchor constraintEqualToAnchor:_card.bottomAnchor constant:-14],
            [row.leadingAnchor constraintEqualToAnchor:_card.leadingAnchor constant:16],
            [row.trailingAnchor constraintEqualToAnchor:_card.trailingAnchor constant:-10]
        ]];
    }
    return self;
}

- (void)toggled { TWKSetBool(_item.key, _tg.on); }
- (void)starTapped { if (_onStar) _onStar(); }

- (void)configure:(TWKItem *)it showCat:(BOOL)showCat {
    self.item = it;
    TWKKind k = it.kind;
    BOOL section = (k == TWKKSection), note = (k == TWKKNote), plan = (k == TWKKPlan);
    _card.layer.cornerRadius = TWKRadius();
    _card.backgroundColor = (section || note) ? [UIColor clearColor] : (plan ? [TWKSurface() colorWithAlphaComponent:0.55] : TWKSurface());

    _t.text = it.title;
    _t.hidden = note || !it.title.length;
    _t.font = [UIFont systemFontOfSize:section ? 13 : 16 weight:section ? UIFontWeightBold : UIFontWeightSemibold];
    _t.textColor = section ? TWKOnVar() : (k == TWKKButton ? TWKPrimary() : (plan ? TWKOnVar() : TWKOnSurface()));

    NSString *sub = it.sub;
    if (showCat && !note && !section && it.cat.length) sub = sub.length ? [NSString stringWithFormat:@"%@ · %@", sub, it.cat] : it.cat;
    _s.text = sub;
    _s.hidden = !sub.length || section;
    _s.textColor = TWKOnVar();

    _tg.hidden = (k != TWKKSwitch);
    if (!_tg.hidden) [_tg setOn:TWKBool(it.key, it.def) animated:NO];

    BOOL hasValue = (k == TWKKChoice || k == TWKKLink);
    _v.hidden = !hasValue;
    if (hasValue) _v.text = it.valueText ? it.valueText() : TWKChoiceText(it);
    _v.textColor = TWKPrimary();
    _ch.hidden = !hasValue;
    _ch.textColor = TWKOnVar();

    BOOL starrable = (k == TWKKSwitch || k == TWKKChoice || k == TWKKButton || k == TWKKLink);
    _star.hidden = !starrable;
    if (starrable) {
        BOOL fav = [TWKFavs() containsObject:it.title];
        [_star setTitle:fav ? @"★" : @"☆" forState:UIControlStateNormal];
        [_star setTitleColor:fav ? TWKPrimary() : TWKOnVar() forState:UIControlStateNormal];
    }
}
@end

@interface TWKCatCell : UITableViewCell
- (void)configure:(NSDictionary *)c;
@end

@implementation TWKCatCell {
    UIView *_card;
    UILabel *_e, *_t, *_d, *_ch;
}
- (instancetype)initWithStyle:(UITableViewCellStyle)st reuseIdentifier:(NSString *)rid {
    self = [super initWithStyle:st reuseIdentifier:rid];
    if (self) {
        self.backgroundColor = [UIColor clearColor];
        self.selectionStyle = UITableViewCellSelectionStyleNone;
        _card = [UIView new];
        _card.translatesAutoresizingMaskIntoConstraints = NO;
        [self.contentView addSubview:_card];
        _e = TWKLbl(@"", 30, UIFontWeightRegular, TWKOnSurface());
        _t = TWKLbl(@"", 18, UIFontWeightBold, TWKOnSurface());
        _d = TWKLbl(@"", 12, UIFontWeightRegular, TWKOnVar());
        _ch = TWKLbl(@"›", 26, UIFontWeightMedium, TWKOnVar());
        UIStackView *text = TWKStk(UILayoutConstraintAxisVertical, 2);
        [text addArrangedSubview:_t];
        [text addArrangedSubview:_d];
        UIStackView *row = TWKStk(UILayoutConstraintAxisHorizontal, 14);
        row.alignment = UIStackViewAlignmentCenter;
        row.translatesAutoresizingMaskIntoConstraints = NO;
        [row addArrangedSubview:_e];
        [row addArrangedSubview:text];
        [row addArrangedSubview:_ch];
        [_card addSubview:row];
        [NSLayoutConstraint activateConstraints:@[
            [_card.topAnchor constraintEqualToAnchor:self.contentView.topAnchor constant:5],
            [_card.bottomAnchor constraintEqualToAnchor:self.contentView.bottomAnchor constant:-5],
            [_card.leadingAnchor constraintEqualToAnchor:self.contentView.leadingAnchor constant:14],
            [_card.trailingAnchor constraintEqualToAnchor:self.contentView.trailingAnchor constant:-14],
            [row.topAnchor constraintEqualToAnchor:_card.topAnchor constant:18],
            [row.bottomAnchor constraintEqualToAnchor:_card.bottomAnchor constant:-18],
            [row.leadingAnchor constraintEqualToAnchor:_card.leadingAnchor constant:18],
            [row.trailingAnchor constraintEqualToAnchor:_card.trailingAnchor constant:-18]
        ]];
    }
    return self;
}
- (void)configure:(NSDictionary *)c {
    _card.layer.cornerRadius = TWKRadius() + 4;
    _card.backgroundColor = TWKSurface();
    _e.text = c[@"e"];
    _t.text = c[@"n"];
    _t.textColor = TWKOnSurface();
    _d.text = c[@"d"];
    _d.textColor = TWKOnVar();
    _ch.textColor = TWKOnVar();
}
- (void)setHighlighted:(BOOL)h animated:(BOOL)a {
    [super setHighlighted:h animated:a];
    [UIView animateWithDuration:0.15 animations:^{ self.transform = h ? CGAffineTransformMakeScale(0.97, 0.97) : CGAffineTransformIdentity; }];
}
@end

#pragma mark - Главный список

@interface TWKListVC : UIViewController <UITableViewDataSource, UITableViewDelegate, UITextFieldDelegate>
@property (nonatomic, copy) NSString *cat;
@end

@implementation TWKListVC {
    UITableView *_table;
    NSArray *_rows;
    NSString *_query;
    UITextField *_search;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = _cat ?: @"Telegram Tweak";
    self.navigationItem.largeTitleDisplayMode = UINavigationItemLargeTitleDisplayModeAlways;
    if (!_cat) {
        self.navigationItem.leftBarButtonItem = [[UIBarButtonItem alloc] initWithTitle:@"Закрыть" style:UIBarButtonItemStylePlain target:self action:@selector(closeTapped)];
    }
    _table = [[UITableView alloc] initWithFrame:self.view.bounds style:UITableViewStylePlain];
    _table.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    _table.dataSource = self;
    _table.delegate = self;
    _table.separatorStyle = UITableViewCellSeparatorStyleNone;
    _table.keyboardDismissMode = UIScrollViewKeyboardDismissModeInteractive;
    _table.rowHeight = UITableViewAutomaticDimension;
    _table.estimatedRowHeight = 72;
    [_table registerClass:[TWKItemCell class] forCellReuseIdentifier:@"item"];
    [_table registerClass:[TWKCatCell class] forCellReuseIdentifier:@"cat"];
    [self.view addSubview:_table];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(refresh) name:kRefresh object:nil];
    [self refresh];
}

- (void)dealloc { [[NSNotificationCenter defaultCenter] removeObserver:self]; }

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    [self refresh];
}

- (void)traitCollectionDidChange:(UITraitCollection *)prev {
    [super traitCollectionDidChange:prev];
    [self refresh];
}

- (void)closeTapped { [self.navigationController dismissViewControllerAnimated:YES completion:nil]; }

- (void)refresh {
    self.view.backgroundColor = TWKBg();
    _table.backgroundColor = TWKBg();
    if (self.navigationController) {
        TWKStyleNav(self.navigationController);
        self.navigationController.navigationBar.prefersLargeTitles = YES;
    }
    if (!_cat) _table.tableHeaderView = [self searchHeader];
    [self rebuild];
}

- (void)rebuild {
    BOOL minimal = TWKInt(@"view_mode", 0) == 1;
    NSArray *all = TWKAllItems();
    NSMutableArray *r = [NSMutableArray array];
    if (!_cat) {
        if (_query.length) {
            for (TWKItem *i in all) {
                if (i.kind == TWKKNote || i.kind == TWKKSection) continue;
                if (minimal && i.kind == TWKKPlan) continue;
                if ([i.kw localizedCaseInsensitiveContainsString:_query]) [r addObject:i];
            }
        } else {
            NSArray *favs = TWKFavs();
            NSMutableArray *fr = [NSMutableArray array];
            for (TWKItem *i in all) {
                BOOL real = (i.kind == TWKKSwitch || i.kind == TWKKChoice || i.kind == TWKKButton || i.kind == TWKKLink);
                if (real && [favs containsObject:i.title]) [fr addObject:i];
            }
            if (fr.count) {
                [r addObject:TWKSection(@"★ ИЗБРАННОЕ")];
                [r addObjectsFromArray:fr];
                [r addObject:TWKSection(@"КАТЕГОРИИ")];
            }
            [r addObjectsFromArray:TWKCatCards(minimal)];
        }
    } else {
        NSMutableArray *plan = [NSMutableArray array];
        for (TWKItem *i in all) {
            if (![i.cat isEqualToString:_cat]) continue;
            if (i.kind == TWKKPlan) [plan addObject:i]; else [r addObject:i];
        }
        if (!minimal && plan.count) {
            [r addObject:TWKSection(@"ЗАПЛАНИРОВАНО")];
            [r addObjectsFromArray:plan];
        }
        NSArray *keys = TWKCategoryKeys(_cat);
        if (keys.count) {
            TWKItem *reset = TWKMk(TWKKButton, _cat, @"125", @"Сбросить категорию", @"Вернуть настройки этой категории к начальным", nil);
            NSString *catName = _cat;
            reset.action = ^(UIViewController *h) {
                TWKConfirm(h, @"Сбросить категорию?", [NSString stringWithFormat:@"Настройки категории «%@» вернутся к начальным.", catName], @"Сбросить", ^{
                    TWKResetKeys(TWKCategoryKeys(catName));
                    TWKRefreshAll();
                });
            };
            [r addObject:reset];
        }
    }
    _rows = r;
    [_table reloadData];
}

#pragma mark Поиск

- (UIView *)searchHeader {
    NSString *keep = _search.text;
    UIView *wrap = [[UIView alloc] initWithFrame:CGRectMake(0, 0, self.view.bounds.size.width, 64)];
    wrap.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    _search = [[UITextField alloc] initWithFrame:CGRectMake(14, 8, wrap.bounds.size.width - 28, 48)];
    _search.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    _search.backgroundColor = TWKSurface();
    _search.layer.cornerRadius = 24;
    _search.textColor = TWKOnSurface();
    _search.tintColor = TWKPrimary();
    _search.font = [UIFont systemFontOfSize:16];
    _search.attributedPlaceholder = [[NSAttributedString alloc] initWithString:@"Поиск по функциям" attributes:@{NSForegroundColorAttributeName: TWKOnVar()}];
    _search.leftView = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 18, 10)];
    _search.leftViewMode = UITextFieldViewModeAlways;
    _search.clearButtonMode = UITextFieldViewModeWhileEditing;
    _search.returnKeyType = UIReturnKeySearch;
    _search.text = keep;
    _search.delegate = self;
    [_search addTarget:self action:@selector(searchChanged) forControlEvents:UIControlEventEditingChanged];
    [wrap addSubview:_search];
    return wrap;
}

- (void)searchChanged {
    _query = [_search.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    [self rebuild];
}

- (BOOL)textFieldShouldReturn:(UITextField *)tf { [tf resignFirstResponder]; return YES; }

#pragma mark Таблица

- (NSInteger)tableView:(UITableView *)t numberOfRowsInSection:(NSInteger)s { return (NSInteger)_rows.count; }

- (UITableViewCell *)tableView:(UITableView *)t cellForRowAtIndexPath:(NSIndexPath *)ip {
    id row = _rows[ip.row];
    if ([row isKindOfClass:[NSDictionary class]]) {
        TWKCatCell *c = [t dequeueReusableCellWithIdentifier:@"cat" forIndexPath:ip];
        [c configure:row];
        return c;
    }
    TWKItemCell *c = [t dequeueReusableCellWithIdentifier:@"item" forIndexPath:ip];
    TWKItem *it = row;
    [c configure:it showCat:(!_cat && _query.length > 0)];
    __weak TWKListVC *weak = self;
    c.onStar = ^{
        TWKToggleFav(it.title);
        [weak rebuild];
    };
    return c;
}

- (void)tableView:(UITableView *)t didSelectRowAtIndexPath:(NSIndexPath *)ip {
    [t deselectRowAtIndexPath:ip animated:YES];
    id row = _rows[ip.row];
    if ([row isKindOfClass:[NSDictionary class]]) {
        TWKListVC *vc = [TWKListVC new];
        vc.cat = row[@"n"];
        [self.navigationController pushViewController:vc animated:YES];
        return;
    }
    TWKItem *it = row;
    if (it.kind == TWKKChoice) {
        [self pick:it];
    } else if ((it.kind == TWKKButton || it.kind == TWKKLink) && it.action) {
        it.action(self);
    } else if (it.kind == TWKKPlan) {
        TWKAlert(self, [NSString stringWithFormat:@"Функция №%ld", (long)it.fid],
                 [NSString stringWithFormat:@"«%@» пока не реализована.\n\nДля неё нужны сведения о классах Telegram. Их можно собрать так: Инструменты → «Диагностика экрана» и «Браузер классов».", it.title]);
    }
}

- (void)pick:(TWKItem *)it {
    UIAlertController *a = [UIAlertController alertControllerWithTitle:it.title message:nil preferredStyle:UIAlertControllerStyleActionSheet];
    for (NSDictionary *d in it.choices) {
        [a addAction:[UIAlertAction actionWithTitle:d[@"t"] style:UIAlertActionStyleDefault handler:^(UIAlertAction *x) {
            TWKSetInt(it.key, [d[@"v"] integerValue]);
            [self rebuild];
        }]];
    }
    [a addAction:[UIAlertAction actionWithTitle:@"Отмена" style:UIAlertActionStyleCancel handler:nil]];
    a.popoverPresentationController.sourceView = self.view;
    a.popoverPresentationController.sourceRect = CGRectMake(self.view.bounds.size.width / 2, self.view.bounds.size.height / 2, 1, 1);
    [self presentViewController:a animated:YES completion:nil];
}
@end

#pragma mark - Текстовая страница

@interface TWKTextVC : UIViewController
@property (nonatomic, copy) NSString *(^provider)(void);
@end

@implementation TWKTextVC {
    UITextView *_tv;
}
- (void)viewDidLoad {
    [super viewDidLoad];
    self.navigationItem.largeTitleDisplayMode = UINavigationItemLargeTitleDisplayModeNever;
    self.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc] initWithTitle:@"Копировать" style:UIBarButtonItemStylePlain target:self action:@selector(copyTapped)];
    _tv = [[UITextView alloc] initWithFrame:self.view.bounds];
    _tv.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    _tv.editable = NO;
    _tv.font = [UIFont monospacedSystemFontOfSize:13 weight:UIFontWeightRegular];
    _tv.textContainerInset = UIEdgeInsetsMake(16, 14, 40, 14);
    [self.view addSubview:_tv];
}
- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    TWKStyleNav(self.navigationController);
    self.view.backgroundColor = TWKBg();
    _tv.backgroundColor = TWKBg();
    _tv.textColor = TWKOnSurface();
    _tv.text = self.provider ? self.provider() : @"";
}
- (void)copyTapped {
    [UIPasteboard generalPasteboard].string = _tv.text;
    TWKAlert(self, @"Скопировано", @"Текст страницы скопирован в буфер обмена.");
}
@end

static UIViewController *TWKTextPage(NSString *title, NSString *(^provider)(void)) {
    TWKTextVC *vc = [TWKTextVC new];
    vc.title = title;
    vc.provider = provider;
    return vc;
}

#pragma mark - Оформление: акцент, режим темы, скругление, предпросмотр

@interface TWKAppearanceVC : UIViewController <UITextFieldDelegate>
@end

@implementation TWKAppearanceVC {
    UIScrollView *_scroll;
    UIStackView *_stack;
    UITextField *_hex;
    UILabel *_msg;
    unsigned int _preview;
    CGFloat _radius;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"Оформление";
    self.navigationItem.largeTitleDisplayMode = UINavigationItemLargeTitleDisplayModeNever;
    _preview = TWKPrimaryHex();
    _radius = TWKRadius();
    _scroll = [UIScrollView new];
    _scroll.translatesAutoresizingMaskIntoConstraints = NO;
    _scroll.keyboardDismissMode = UIScrollViewKeyboardDismissModeInteractive;
    [self.view addSubview:_scroll];
    _stack = TWKStk(UILayoutConstraintAxisVertical, 14);
    _stack.translatesAutoresizingMaskIntoConstraints = NO;
    [_scroll addSubview:_stack];
    [NSLayoutConstraint activateConstraints:@[
        [_scroll.topAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.topAnchor],
        [_scroll.bottomAnchor constraintEqualToAnchor:self.view.bottomAnchor],
        [_scroll.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor],
        [_scroll.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor],
        [_stack.topAnchor constraintEqualToAnchor:_scroll.contentLayoutGuide.topAnchor constant:12],
        [_stack.bottomAnchor constraintEqualToAnchor:_scroll.contentLayoutGuide.bottomAnchor constant:-40],
        [_stack.leadingAnchor constraintEqualToAnchor:_scroll.contentLayoutGuide.leadingAnchor constant:16],
        [_stack.trailingAnchor constraintEqualToAnchor:_scroll.contentLayoutGuide.trailingAnchor constant:-16],
        [_stack.widthAnchor constraintEqualToAnchor:_scroll.frameLayoutGuide.widthAnchor constant:-32]
    ]];
    [self build];
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    TWKStyleNav(self.navigationController);
}

- (UIView *)bubble:(NSString *)text bg:(UIColor *)bg fg:(UIColor *)fg {
    UIView *b = [UIView new];
    b.backgroundColor = bg;
    b.layer.cornerRadius = _radius;
    UILabel *l = TWKLbl(text, 15, UIFontWeightRegular, fg);
    l.translatesAutoresizingMaskIntoConstraints = NO;
    [b addSubview:l];
    [NSLayoutConstraint activateConstraints:@[
        [l.topAnchor constraintEqualToAnchor:b.topAnchor constant:10],
        [l.bottomAnchor constraintEqualToAnchor:b.bottomAnchor constant:-10],
        [l.leadingAnchor constraintEqualToAnchor:b.leadingAnchor constant:14],
        [l.trailingAnchor constraintEqualToAnchor:b.trailingAnchor constant:-14]
    ]];
    return b;
}

- (UIView *)previewCard {
    BOOL dark = self.traitCollection.userInterfaceStyle == UIUserInterfaceStyleDark;
    UIColor *p = TWKHex(_preview);
    UIColor *cont = TWKHex(dark ? TWKMix(_preview, 0x000000, 0.55) : TWKMix(_preview, 0xFFFFFF, 0.78));
    UIColor *onCont = TWKHex(dark ? TWKMix(_preview, 0xFFFFFF, 0.8) : TWKMix(_preview, 0x000000, 0.6));
    CGFloat lum = (((_preview >> 16) & 0xFF) * 0.2126 + ((_preview >> 8) & 0xFF) * 0.7152 + (_preview & 0xFF) * 0.0722) / 255.0;
    UIColor *onP = lum > 0.55 ? [UIColor blackColor] : [UIColor whiteColor];

    UIView *card = [UIView new];
    card.backgroundColor = cont;
    card.layer.cornerRadius = _radius + 4;
    UIStackView *col = TWKStk(UILayoutConstraintAxisVertical, 10);
    col.translatesAutoresizingMaskIntoConstraints = NO;
    [col addArrangedSubview:TWKLbl(@"Предпросмотр", 16, UIFontWeightBold, onCont)];
    UIView *incoming = [self bubble:@"Привет! Как тебе новое оформление?" bg:(dark ? TWKHex(0x2B2930) : [UIColor whiteColor]) fg:(dark ? [UIColor whiteColor] : [UIColor blackColor])];
    UIView *outgoing = [self bubble:@"Выглядит отлично" bg:p fg:onP];
    UIStackView *inRow = TWKStk(UILayoutConstraintAxisHorizontal, 0);
    UIView *sp1 = [UIView new];
    [inRow addArrangedSubview:incoming];
    [inRow addArrangedSubview:sp1];
    UIStackView *outRow = TWKStk(UILayoutConstraintAxisHorizontal, 0);
    UIView *sp2 = [UIView new];
    [outRow addArrangedSubview:sp2];
    [outRow addArrangedSubview:outgoing];
    [col addArrangedSubview:inRow];
    [col addArrangedSubview:outRow];
    [col addArrangedSubview:TWKLbl([NSString stringWithFormat:@"#%@ · скругление %ld", TWKHexString(_preview), (long)_radius], 13, UIFontWeightMedium, onCont)];
    [card addSubview:col];
    [NSLayoutConstraint activateConstraints:@[
        [col.topAnchor constraintEqualToAnchor:card.topAnchor constant:16],
        [col.bottomAnchor constraintEqualToAnchor:card.bottomAnchor constant:-16],
        [col.leadingAnchor constraintEqualToAnchor:card.leadingAnchor constant:16],
        [col.trailingAnchor constraintEqualToAnchor:card.trailingAnchor constant:-16]
    ]];
    return card;
}

- (void)replacePreview {
    UIView *old = _stack.arrangedSubviews.firstObject;
    UIView *fresh = [self previewCard];
    [_stack insertArrangedSubview:fresh atIndex:0];
    [_stack removeArrangedSubview:old];
    [old removeFromSuperview];
}

- (UIView *)section:(NSString *)title content:(NSArray<UIView *> *)views {
    UIView *box = [UIView new];
    box.backgroundColor = TWKSurface();
    box.layer.cornerRadius = TWKRadius() + 4;
    UIStackView *c = TWKStk(UILayoutConstraintAxisVertical, 12);
    c.translatesAutoresizingMaskIntoConstraints = NO;
    [c addArrangedSubview:TWKLbl(title, 18, UIFontWeightBold, TWKOnSurface())];
    for (UIView *v in views) [c addArrangedSubview:v];
    [box addSubview:c];
    [NSLayoutConstraint activateConstraints:@[
        [c.topAnchor constraintEqualToAnchor:box.topAnchor constant:16],
        [c.bottomAnchor constraintEqualToAnchor:box.bottomAnchor constant:-16],
        [c.leadingAnchor constraintEqualToAnchor:box.leadingAnchor constant:16],
        [c.trailingAnchor constraintEqualToAnchor:box.trailingAnchor constant:-16]
    ]];
    return box;
}

- (void)build {
    self.view.backgroundColor = TWKBg();
    for (UIView *v in [_stack.arrangedSubviews copy]) {
        [_stack removeArrangedSubview:v];
        [v removeFromSuperview];
    }
    [_stack addArrangedSubview:[self previewCard]];

    // палитра
    NSMutableArray *rows = [NSMutableArray array];
    NSArray *pal = TWKPalettes();
    for (int r = 0; r < 2; r++) {
        UIStackView *row = TWKStk(UILayoutConstraintAxisHorizontal, 12);
        row.distribution = UIStackViewDistributionFillEqually;
        for (int c = 0; c < 4; c++) {
            NSInteger idx = r * 4 + c;
            UIButton *b = [UIButton buttonWithType:UIButtonTypeCustom];
            b.tag = idx;
            unsigned int p = [pal[idx][@"p"] unsignedIntValue];
            b.backgroundColor = TWKHex(p);
            b.layer.cornerRadius = 22;
            [b.heightAnchor constraintEqualToConstant:44].active = YES;
            if (p == _preview) {
                b.layer.borderWidth = 3;
                b.layer.borderColor = TWKOnSurface().CGColor;
            }
            [b addTarget:self action:@selector(paletteTapped:) forControlEvents:UIControlEventTouchUpInside];
            [row addArrangedSubview:b];
        }
        [rows addObject:row];
    }
    [_stack addArrangedSubview:[self section:@"Акцентный цвет №2" content:rows]];

    // HEX
    _hex = [UITextField new];
    _hex.placeholder = @"Например 7E57D1";
    _hex.text = TWKHexString(_preview);
    _hex.autocapitalizationType = UITextAutocapitalizationTypeAllCharacters;
    _hex.autocorrectionType = UITextAutocorrectionTypeNo;
    _hex.textColor = TWKOnSurface();
    _hex.tintColor = TWKPrimary();
    _hex.backgroundColor = TWKContainer();
    _hex.layer.cornerRadius = 22;
    _hex.leftView = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 16, 10)];
    _hex.leftViewMode = UITextFieldViewModeAlways;
    _hex.delegate = self;
    [_hex.heightAnchor constraintEqualToConstant:44].active = YES;
    [_hex addTarget:self action:@selector(hexChanged) forControlEvents:UIControlEventEditingChanged];
    UIStackView *br = TWKStk(UILayoutConstraintAxisHorizontal, 10);
    br.distribution = UIStackViewDistributionFillEqually;
    [br addArrangedSubview:TWKBtn(@"Сбросить", NO, self, @selector(resetTapped))];
    [br addArrangedSubview:TWKBtn(@"Применить", YES, self, @selector(applyTapped))];
    _msg = TWKLbl(@"", 12, UIFontWeightMedium, TWKOnVar());
    [_stack addArrangedSubview:[self section:@"Свой цвет (HEX) №3" content:@[_hex, br, _msg]]];

    // режим темы
    UIStackView *modes = TWKStk(UILayoutConstraintAxisHorizontal, 8);
    modes.distribution = UIStackViewDistributionFillEqually;
    NSArray *names = @[@"Авто", @"Светлая", @"Тёмная"];
    NSInteger cur = TWKInt(@"ui_mode", 0);
    for (NSInteger i = 0; i < 3; i++) {
        UIButton *b = TWKBtn(names[i], i == cur, self, @selector(modeTapped:));
        b.tag = i;
        [modes addArrangedSubview:b];
    }
    [_stack addArrangedSubview:[self section:@"Режим темы №5–7" content:@[modes]]];

    // скругление
    UISlider *sl = [UISlider new];
    sl.minimumValue = 8;
    sl.maximumValue = 36;
    sl.value = (float)_radius;
    sl.minimumTrackTintColor = TWKPrimary();
    [sl addTarget:self action:@selector(radiusChanging:) forControlEvents:UIControlEventValueChanged];
    [sl addTarget:self action:@selector(radiusDone:) forControlEvents:UIControlEventTouchUpInside | UIControlEventTouchUpOutside];
    [_stack addArrangedSubview:[self section:@"Радиус скругления №8" content:@[sl]]];

    [_stack addArrangedSubview:TWKLbl(@"Сейчас оформление применяется к интерфейсу самого твика. Применение к Telegram появится после диагностики его экранов.", 12, UIFontWeightRegular, TWKOnVar())];
}

- (void)paletteTapped:(UIButton *)b {
    TWKSetStr(@"accent_hex", @"");
    TWKSetInt(@"accent", b.tag);
    _preview = TWKPrimaryHex();
    [self build];
    TWKStyleNav(self.navigationController);
}

- (void)hexChanged {
    unsigned int v;
    if (TWKParseHex(_hex.text, &v)) {
        _preview = v;
        _msg.text = @"";
        [self replacePreview];
    } else {
        _msg.text = @"Нужно 6 символов: цифры 0–9 и буквы A–F";
    }
}

- (void)applyTapped {
    unsigned int v;
    if (!TWKParseHex(_hex.text, &v)) {
        _msg.text = @"Нужно 6 символов: цифры 0–9 и буквы A–F";
        return;
    }
    [_hex resignFirstResponder];
    TWKSetStr(@"accent_hex", TWKHexString(v));
    _preview = v;
    [self build];
    _msg.text = @"Применено ✓";
    TWKStyleNav(self.navigationController);
}

- (void)resetTapped {
    [_hex resignFirstResponder];
    TWKResetAccent();
    _preview = TWKPrimaryHex();
    [self build];
    _msg.text = @"Цвет сброшен к стандартному";
    TWKStyleNav(self.navigationController);
}

- (void)modeTapped:(UIButton *)b {
    TWKSetInt(@"ui_mode", b.tag);
    TWKStyleNav(self.navigationController);
    [self build];
}

- (void)radiusChanging:(UISlider *)s {
    _radius = (CGFloat)lround(s.value);
    [self replacePreview];
}

- (void)radiusDone:(UISlider *)s {
    TWKSetInt(@"radius", (NSInteger)lround(s.value));
    [self build];
}

- (BOOL)textFieldShouldReturn:(UITextField *)tf { [tf resignFirstResponder]; return YES; }
@end

static UIViewController *TWKAppearancePage(void) { return [TWKAppearanceVC new]; }

#pragma mark - Темы

@interface TWKThemesVC : UITableViewController
@end

@implementation TWKThemesVC {
    NSArray *_themes;
}

- (instancetype)init { return [super initWithStyle:UITableViewStylePlain]; }

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"Темы";
    self.navigationItem.largeTitleDisplayMode = UINavigationItemLargeTitleDisplayModeNever;
    self.navigationItem.rightBarButtonItems = @[
        [[UIBarButtonItem alloc] initWithTitle:@"Сохранить" style:UIBarButtonItemStylePlain target:self action:@selector(saveCurrent)],
        [[UIBarButtonItem alloc] initWithTitle:@"Импорт" style:UIBarButtonItemStylePlain target:self action:@selector(importTheme)]
    ];
    self.tableView.separatorStyle = UITableViewCellSeparatorStyleNone;
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    TWKStyleNav(self.navigationController);
    self.view.backgroundColor = TWKBg();
    self.tableView.backgroundColor = TWKBg();
    [self reload];
}

- (void)reload {
    id t = TWKObj(@"themes");
    _themes = [t isKindOfClass:[NSArray class]] ? t : @[];
    [self.tableView reloadData];
}

- (NSInteger)tableView:(UITableView *)t numberOfRowsInSection:(NSInteger)s { return MAX((NSInteger)1, (NSInteger)_themes.count); }

- (UITableViewCell *)tableView:(UITableView *)t cellForRowAtIndexPath:(NSIndexPath *)ip {
    UITableViewCell *c = [t dequeueReusableCellWithIdentifier:@"th"];
    if (!c) c = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"th"];
    c.backgroundColor = [UIColor clearColor];
    c.selectionStyle = UITableViewCellSelectionStyleNone;
    if (!_themes.count) {
        c.textLabel.text = @"Сохранённых тем пока нет";
        c.textLabel.textColor = TWKOnVar();
        c.detailTextLabel.text = @"Нажми «Сохранить», чтобы запомнить текущее оформление";
        c.detailTextLabel.textColor = TWKOnVar();
        return c;
    }
    NSDictionary *d = _themes[ip.row];
    NSArray *modes = @[@"авто", @"светлая", @"тёмная"];
    NSInteger m = [d[@"mode"] integerValue];
    c.textLabel.text = [NSString stringWithFormat:@"%@  ·  #%@", d[@"name"], d[@"hex"]];
    c.textLabel.textColor = TWKOnSurface();
    c.detailTextLabel.text = [NSString stringWithFormat:@"%@, скругление %@", modes[MAX(0, MIN(2, m))], d[@"radius"]];
    c.detailTextLabel.textColor = TWKOnVar();
    unsigned int hx = 0;
    TWKParseHex(d[@"hex"], &hx);
    c.imageView.image = nil;
    c.accessoryView = ({ UIView *dot = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 28, 28)]; dot.backgroundColor = TWKHex(hx); dot.layer.cornerRadius = 14; dot; });
    return c;
}

- (void)tableView:(UITableView *)t didSelectRowAtIndexPath:(NSIndexPath *)ip {
    [t deselectRowAtIndexPath:ip animated:YES];
    if (!_themes.count) return;
    NSDictionary *d = _themes[ip.row];
    UIAlertController *a = [UIAlertController alertControllerWithTitle:d[@"name"] message:nil preferredStyle:UIAlertControllerStyleActionSheet];
    [a addAction:[UIAlertAction actionWithTitle:@"Применить" style:UIAlertActionStyleDefault handler:^(UIAlertAction *x) {
        TWKSetStr(@"accent_hex", d[@"hex"]);
        TWKSetInt(@"ui_mode", [d[@"mode"] integerValue]);
        TWKSetInt(@"radius", [d[@"radius"] integerValue]);
        TWKStyleNav(self.navigationController);
        [self reload];
    }]];
    [a addAction:[UIAlertAction actionWithTitle:@"Экспортировать (в буфер)" style:UIAlertActionStyleDefault handler:^(UIAlertAction *x) {
        NSData *j = [NSJSONSerialization dataWithJSONObject:d options:NSJSONWritingPrettyPrinted error:nil];
        [UIPasteboard generalPasteboard].string = j ? [[NSString alloc] initWithData:j encoding:NSUTF8StringEncoding] : @"";
        TWKAlert(self, @"Экспорт темы", @"Тема скопирована в буфер обмена.");
    }]];
    [a addAction:[UIAlertAction actionWithTitle:@"Удалить" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *x) {
        NSMutableArray *m = [self->_themes mutableCopy];
        [m removeObjectAtIndex:ip.row];
        TWKSetObj(@"themes", m);
        [self reload];
    }]];
    [a addAction:[UIAlertAction actionWithTitle:@"Отмена" style:UIAlertActionStyleCancel handler:nil]];
    a.popoverPresentationController.sourceView = self.view;
    a.popoverPresentationController.sourceRect = CGRectMake(self.view.bounds.size.width / 2, self.view.bounds.size.height / 2, 1, 1);
    [self presentViewController:a animated:YES completion:nil];
}

- (void)addTheme:(NSDictionary *)d {
    NSMutableArray *m = [_themes mutableCopy];
    [m addObject:d];
    TWKSetObj(@"themes", m);
    [self reload];
}

- (void)saveCurrent {
    UIAlertController *a = [UIAlertController alertControllerWithTitle:@"Сохранить тему" message:@"Название для текущего оформления" preferredStyle:UIAlertControllerStyleAlert];
    [a addTextFieldWithConfigurationHandler:^(UITextField *tf) { tf.text = [NSString stringWithFormat:@"Тема %lu", (unsigned long)(self->_themes.count + 1)]; }];
    [a addAction:[UIAlertAction actionWithTitle:@"Отмена" style:UIAlertActionStyleCancel handler:nil]];
    [a addAction:[UIAlertAction actionWithTitle:@"Сохранить" style:UIAlertActionStyleDefault handler:^(UIAlertAction *x) {
        NSString *name = a.textFields.firstObject.text.length ? a.textFields.firstObject.text : @"Тема";
        [self addTheme:@{@"name": name, @"hex": TWKHexString(TWKPrimaryHex()), @"mode": @(TWKInt(@"ui_mode", 0)), @"radius": @((NSInteger)TWKRadius())}];
    }]];
    [self presentViewController:a animated:YES completion:nil];
}

- (void)importTheme {
    NSData *j = [[UIPasteboard generalPasteboard].string dataUsingEncoding:NSUTF8StringEncoding];
    id obj = j ? [NSJSONSerialization JSONObjectWithData:j options:0 error:nil] : nil;
    unsigned int hx;
    if (![obj isKindOfClass:[NSDictionary class]] || ![obj[@"hex"] isKindOfClass:[NSString class]] || !TWKParseHex(obj[@"hex"], &hx)) {
        TWKAlert(self, @"Импорт темы", @"В буфере обмена нет темы. Сначала экспортируй её через меню темы.");
        return;
    }
    NSInteger mode = [obj[@"mode"] integerValue];
    NSInteger radius = [obj[@"radius"] integerValue];
    [self addTheme:@{@"name": [obj[@"name"] isKindOfClass:[NSString class]] ? obj[@"name"] : @"Импортированная",
                     @"hex": TWKHexString(hx), @"mode": @(MAX(0, MIN(2, mode))), @"radius": @(MAX(8, MIN(36, radius ?: 24)))}];
}
@end

static UIViewController *TWKThemesPage(void) { return [TWKThemesVC new]; }

#pragma mark - Браузер классов

@interface TWKClassVC : UIViewController <UITableViewDataSource, UITableViewDelegate, UITextFieldDelegate>
@end

@implementation TWKClassVC {
    UITextField *_f;
    UITableView *_t;
    NSArray *_rows;
    UILabel *_hint;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"Браузер классов";
    self.navigationItem.largeTitleDisplayMode = UINavigationItemLargeTitleDisplayModeNever;
    self.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc] initWithTitle:@"Копировать всё" style:UIBarButtonItemStylePlain target:self action:@selector(copyAll)];

    _f = [UITextField new];
    _f.translatesAutoresizingMaskIntoConstraints = NO;
    _f.autocapitalizationType = UITextAutocapitalizationTypeNone;
    _f.autocorrectionType = UITextAutocorrectionTypeNo;
    _f.returnKeyType = UIReturnKeySearch;
    _f.layer.cornerRadius = 22;
    _f.leftView = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 16, 10)];
    _f.leftViewMode = UITextFieldViewModeAlways;
    _f.delegate = self;
    [_f addTarget:self action:@selector(run) forControlEvents:UIControlEventEditingChanged];
    [self.view addSubview:_f];

    UIScrollView *chips = [UIScrollView new];
    chips.translatesAutoresizingMaskIntoConstraints = NO;
    chips.showsHorizontalScrollIndicator = NO;
    UIStackView *cs = TWKStk(UILayoutConstraintAxisHorizontal, 8);
    cs.translatesAutoresizingMaskIntoConstraints = NO;
    for (NSString *n in @[@"Telegram", @"Chat", @"ChatList", @"Settings", @"Node", @"Theme", @"Message", @"Presentation"]) {
        UIButton *b = TWKBtn(n, NO, self, @selector(chipTapped:));
        [b setContentEdgeInsets:UIEdgeInsetsMake(0, 16, 0, 16)];
        [cs addArrangedSubview:b];
    }
    [chips addSubview:cs];
    [self.view addSubview:chips];

    _hint = TWKLbl(@"", 12, UIFontWeightRegular, TWKOnVar());
    _hint.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:_hint];

    _t = [UITableView new];
    _t.translatesAutoresizingMaskIntoConstraints = NO;
    _t.dataSource = self;
    _t.delegate = self;
    _t.keyboardDismissMode = UIScrollViewKeyboardDismissModeInteractive;
    [self.view addSubview:_t];

    UILayoutGuide *g = self.view.safeAreaLayoutGuide;
    [NSLayoutConstraint activateConstraints:@[
        [_f.topAnchor constraintEqualToAnchor:g.topAnchor constant:10],
        [_f.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor constant:14],
        [_f.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor constant:-14],
        [_f.heightAnchor constraintEqualToConstant:44],
        [chips.topAnchor constraintEqualToAnchor:_f.bottomAnchor constant:8],
        [chips.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor],
        [chips.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor],
        [chips.heightAnchor constraintEqualToConstant:44],
        [cs.topAnchor constraintEqualToAnchor:chips.contentLayoutGuide.topAnchor],
        [cs.bottomAnchor constraintEqualToAnchor:chips.contentLayoutGuide.bottomAnchor],
        [cs.leadingAnchor constraintEqualToAnchor:chips.contentLayoutGuide.leadingAnchor constant:14],
        [cs.trailingAnchor constraintEqualToAnchor:chips.contentLayoutGuide.trailingAnchor constant:-14],
        [cs.heightAnchor constraintEqualToAnchor:chips.frameLayoutGuide.heightAnchor],
        [_hint.topAnchor constraintEqualToAnchor:chips.bottomAnchor constant:4],
        [_hint.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor constant:16],
        [_hint.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor constant:-16],
        [_t.topAnchor constraintEqualToAnchor:_hint.bottomAnchor constant:6],
        [_t.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor],
        [_t.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor],
        [_t.bottomAnchor constraintEqualToAnchor:self.view.bottomAnchor]
    ]];
    _hint.text = @"Введи часть названия класса или выбери фильтр. Нажми на строку, чтобы скопировать название.";
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    TWKStyleNav(self.navigationController);
    self.view.backgroundColor = TWKBg();
    _t.backgroundColor = TWKBg();
    _f.backgroundColor = TWKSurface();
    _f.textColor = TWKOnSurface();
    _f.tintColor = TWKPrimary();
    _f.attributedPlaceholder = [[NSAttributedString alloc] initWithString:@"Название класса" attributes:@{NSForegroundColorAttributeName: TWKOnVar()}];
}

- (void)chipTapped:(UIButton *)b {
    _f.text = [b titleForState:UIControlStateNormal];
    [self run];
}

- (void)run {
    NSString *q = [_f.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (!q.length) {
        _rows = @[];
        [_t reloadData];
        return;
    }
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
        NSArray *r = TWKClassNames(q, 300);
        dispatch_async(dispatch_get_main_queue(), ^{
            self->_rows = r;
            self->_hint.text = [NSString stringWithFormat:@"Показано: %lu (максимум 300). Нажми на строку, чтобы скопировать название.", (unsigned long)r.count];
            [self->_t reloadData];
        });
    });
}

- (void)copyAll {
    [UIPasteboard generalPasteboard].string = [_rows componentsJoinedByString:@"\n"];
    TWKAlert(self, @"Скопировано", [NSString stringWithFormat:@"Названий классов: %lu.", (unsigned long)_rows.count]);
}

- (BOOL)textFieldShouldReturn:(UITextField *)tf { [tf resignFirstResponder]; return YES; }

- (NSInteger)tableView:(UITableView *)t numberOfRowsInSection:(NSInteger)s { return (NSInteger)_rows.count; }

- (UITableViewCell *)tableView:(UITableView *)t cellForRowAtIndexPath:(NSIndexPath *)ip {
    UITableViewCell *c = [t dequeueReusableCellWithIdentifier:@"cls"];
    if (!c) c = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"cls"];
    c.backgroundColor = [UIColor clearColor];
    c.textLabel.font = [UIFont monospacedSystemFontOfSize:12 weight:UIFontWeightRegular];
    c.textLabel.textColor = TWKOnSurface();
    c.textLabel.numberOfLines = 0;
    c.textLabel.text = _rows[ip.row];
    return c;
}

- (void)tableView:(UITableView *)t didSelectRowAtIndexPath:(NSIndexPath *)ip {
    [t deselectRowAtIndexPath:ip animated:YES];
    [UIPasteboard generalPasteboard].string = _rows[ip.row];
    _hint.text = [NSString stringWithFormat:@"Скопировано: %@", _rows[ip.row]];
}
@end

static UIViewController *TWKClassPage(void) { return [TWKClassVC new]; }

#pragma mark - Открытие

@implementation TWKSettings

+ (void)open {
    UIViewController *host = TWKTopVC();
    if (!host) return;
    if ([host.presentedViewController isKindOfClass:[UINavigationController class]]) return;
    void (^show)(void) = ^{
        TWKListVC *root = [TWKListVC new];
        UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:root];
        nav.modalPresentationStyle = UIModalPresentationFullScreen;
        nav.navigationBar.prefersLargeTitles = YES;
        TWKStyleNav(nav);
        [host presentViewController:nav animated:YES completion:nil];
        TWKLog(@"Настройки открыты");
    };
    if (TWKBool(@"lock", NO)) {
        TWKAuthenticate(^(BOOL ok) { if (ok) show(); });
    } else {
        show();
    }
}

@end
