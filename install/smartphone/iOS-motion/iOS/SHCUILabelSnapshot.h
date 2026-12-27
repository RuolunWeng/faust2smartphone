#pragma once
#import <Foundation/Foundation.h>
#include <cstring>
#include <cfloat>

// Display-only, owned values; never use labels as parameter identifiers.
static inline BOOL SHCCollectUILabels(NSArray *items, NSMutableDictionary *labels,
                                    NSUInteger depth, NSUInteger *count)
{
    if (depth > 32 || ![items isKindOfClass:[NSArray class]]) return NO;
    for (id item in items) {
        if (++*count > 4096 || ![item isKindOfClass:[NSDictionary class]]) return NO;
        id children = item[@"items"];
        if (children && !SHCCollectUILabels(children, labels, depth + 1, count)) return NO;
        id address = item[@"address"];
        id label = item[@"label"];
        if (!address) continue;
        if (![address isKindOfClass:[NSString class]] || ![address hasPrefix:@"/"] ||
            [address length] > 4096 || labels[address]) return NO;
        if ([label isKindOfClass:[NSString class]] && [label length] > 0 && [label length] <= 1024)
            labels[address] = label;
        else labels[address] = @"";
    }
    return YES;
}

static inline NSDictionary *SHCReadUI(const char *json)
{
    if (!json) return @{};
    const size_t limit = 1024 * 1024;
    size_t length = strnlen(json, limit + 1);
    if (!length || length > limit) return @{};
    // Bound Foundation's recursive parser before decoding unrelated metadata too.
    NSUInteger nesting = 0;
    bool quoted = false, escaped = false;
    for (size_t i = 0; i < length; ++i) {
        const char ch = json[i];
        if (quoted) {
            if (escaped) escaped = false;
            else if (ch == '\\') escaped = true;
            else if (ch == '"') quoted = false;
        } else if (ch == '"') quoted = true;
        else if (ch == '{' || ch == '[') { if (++nesting > 128) return @{}; }
        else if (ch == '}' || ch == ']') { if (!nesting) return @{}; --nesting; }
    }
    if (quoted || nesting) return @{};
    NSData *data = [NSData dataWithBytes:json length:length];
    id root = [NSJSONSerialization JSONObjectWithData:data options:0 error:NULL];
    if (![root isKindOfClass:[NSDictionary class]]) return @{};
    return root;
}

static inline NSDictionary *SHCUILabelSnapshot(const char *json)
{
    NSDictionary *root = SHCReadUI(json);
    NSMutableDictionary *labels = [NSMutableDictionary dictionary];
    NSUInteger count = 0;
    if (!SHCCollectUILabels(root[@"ui"], labels, 0, &count)) return @{};
    return [NSDictionary dictionaryWithDictionary:labels];
}

// Presentation only. Preserve the authored DSP, metadata and binding addresses.
static inline BOOL SHCExtraRows(NSArray *items, BOOL restricted,
                               NSMutableArray *rows, NSMutableSet *tabs) {
    for (NSDictionary *node in items) {
        NSArray *meta = node[@"meta"];
        if (meta && ![meta isKindOfClass:NSArray.class]) return NO;
        if (node[@"items"]) {
            if (!SHCExtraRows(node[@"items"], restricted || meta.count, rows, tabs)) return NO;
            continue;
        }
        NSString *path = node[@"address"];
        if (path.length < 2) return NO;
        for (NSDictionary *entry in meta) {
            if (![entry isKindOfClass:NSDictionary.class]) return NO;
            NSString *layout = entry[@"SHCUI"];
            if (!layout) continue;
            if (![layout isKindOfClass:NSString.class]) return NO;
            NSCharacterSet *spaces = NSCharacterSet.whitespaceAndNewlineCharacterSet;
            [tabs addObject:[[layout stringByTrimmingCharactersInSet:spaces]
                             componentsSeparatedByCharactersInSet:spaces].firstObject];
        }
        if (restricted || meta.count || ![node[@"type"] isEqual:@"hslider"] ||
            [path hasSuffix:@"_X"] || [path hasSuffix:@"_Y"]) continue;
        for (NSString *key in @[@"min", @"max", @"step", @"init"]) {
            if (![node[key] isKindOfClass:NSNumber.class] ||
                CFGetTypeID((__bridge CFTypeRef)node[key]) == CFBooleanGetTypeID()) return NO;
        }
        double lo = [node[@"min"] doubleValue], hi = [node[@"max"] doubleValue];
        double step = [node[@"step"] doubleValue], initial = [node[@"init"] doubleValue];
        if (!(lo >= -FLT_MAX && hi <= FLT_MAX && lo < hi && initial >= lo && initial <= hi &&
              step > 0 && step <= hi - lo) || rows.count >= 4) return NO;
        [rows addObject:path];
    }
    return YES;
}

static inline NSDictionary *SHCExtraPage(const char *json) {
    NSArray *items = SHCReadUI(json)[@"ui"];
    NSUInteger count = 0;
    NSMutableArray *rows = [NSMutableArray array];
    NSMutableSet *tabs = [NSMutableSet set];
    if (!SHCCollectUILabels(items, [NSMutableDictionary dictionary], 0, &count) ||
        !SHCExtraRows(items, NO, rows, tabs)) return nil;
    NSString *title = @"Extra";
    for (int n = 2; [tabs containsObject:title]; ++n)
        title = [NSString stringWithFormat:@"Extra%d", n];
    NSMutableDictionary *page = [NSMutableDictionary dictionary];
    int y = 4;
    for (NSString *path in rows) {
        page[path] = [NSString stringWithFormat:@"%@ hslider 6 %d 88 19 80 160 160 255", title, y];
        y += 24;
    }
    return page;
}

static inline NSComparisonResult SHCCompareTabs(NSString *left, NSString *right, NSString *generated) {
    BOOL a = [left isEqualToString:generated], b = [right isEqualToString:generated];
    if (a != b) return a ? NSOrderedDescending : NSOrderedAscending;
    NSComparisonResult order = [left caseInsensitiveCompare:right];
    return order == NSOrderedSame ? [left compare:right] : order;
}
