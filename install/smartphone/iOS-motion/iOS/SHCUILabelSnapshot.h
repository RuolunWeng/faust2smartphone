#pragma once
#import <Foundation/Foundation.h>
#include <cstring>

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

static inline NSDictionary *SHCUILabelSnapshot(const char *json)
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
    NSMutableDictionary *labels = [NSMutableDictionary dictionary];
    NSUInteger count = 0;
    if (!SHCCollectUILabels(root[@"ui"], labels, 0, &count)) return @{};
    return [NSDictionary dictionaryWithDictionary:labels];
}
