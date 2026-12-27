#import "SHCUILabelSnapshot.h"
#include <cassert>

static NSDictionary *plan(NSArray *items) {
    NSData *data = [NSJSONSerialization dataWithJSONObject:@{@"ui": items} options:0 error:NULL];
    return SHCExtraPage([[[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding] UTF8String]);
}

static NSDictionary *slider(NSString *path, NSArray *meta) {
    return @{@"type": @"hslider", @"address": path, @"min": @-1, @"max": @1,
             @"init": @0, @"step": @0.01, @"meta": meta};
}

int main(int argc, char **argv) {
    @autoreleasepool {
        NSArray *tabs = [@[@"Right", @"Extra2", @"Left", @"Extra"] sortedArrayUsingComparator:
            ^NSComparisonResult(NSString *a, NSString *b) { return SHCCompareTabs(a, b, @"Extra2"); }];
        assert([[tabs componentsJoinedByString:@","] isEqual:@"Extra,Left,Right,Extra2"]);
        assert(SHCCompareTabs(@"Extra", @"Left", nil) == NSOrderedAscending);
        assert(SHCCompareTabs(@"Extra", @"Left", @"Extra") == NSOrderedDescending);
        NSArray *items = @[
            slider(@"/x", @[@{@"SHCUI": @"Extra hslider 5 5 80 30 20 30 40 255"}]),
            slider(@"/local", @[@{@"remote": @"off"}]),
            slider(@"/motion", @[@{@"acc": @"0 0 -1 0 1"}]),
            slider(@"/Pad_X", @[]), slider(@"/Pad_Y", @[]),
            slider(@"/a/Amount", @[]), slider(@"/b/Amount", @[])
        ];
        NSDictionary *page = plan(items);
        assert(page.count == 2 && [page isEqual:plan(items)]);
        assert([page[@"/a/Amount"] hasPrefix:@"Extra2 hslider 6 4 "]);
        assert([page[@"/b/Amount"] hasPrefix:@"Extra2 hslider 6 28 "]);
        assert(!plan([items arrayByAddingObject:items.lastObject]));
        NSMutableArray *many = [NSMutableArray array];
        for (int n = 0; n < 5; ++n)
            [many addObject:slider([NSString stringWithFormat:@"/s%d", n], @[])];
        assert(!plan(many));
        assert(!SHCExtraPage("{"));
        for (int i = 1; i < argc; ++i) {
            NSString *s = [NSString stringWithContentsOfFile:@(argv[i]) encoding:NSUTF8StringEncoding error:NULL];
            NSDictionary *result = SHCExtraPage(s.UTF8String);
            assert(result && [result isEqual:SHCExtraPage(s.UTF8String)]);
            NSData *out = [NSJSONSerialization dataWithJSONObject:result options:NSJSONWritingSortedKeys error:NULL];
            fwrite(out.bytes, 1, out.length, stdout);
            puts("");
        }
    }
}
