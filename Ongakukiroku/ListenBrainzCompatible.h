#import <Foundation/Foundation.h>
#import <SAMKeychain/SAMKeychain.h>

// API roots must be explicit HTTPS URLs, not full endpoint URLs.
static inline NSString *OKListenRoot(NSString *input) {
    if (![input isKindOfClass:NSString.class]) return nil;
    NSString *value = [input stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
    if (!value.length || [value rangeOfCharacterFromSet:NSCharacterSet.whitespaceAndNewlineCharacterSet].location != NSNotFound || [value rangeOfCharacterFromSet:NSCharacterSet.controlCharacterSet].location != NSNotFound || [value containsString:@"\\"] || [value containsString:@"%"] ) return nil;
    NSURLComponents *parts = [NSURLComponents componentsWithString:value];
    if (![[parts.scheme lowercaseString] isEqualToString:@"https"] || !parts.host.length || parts.user != nil || parts.password != nil || parts.query != nil || parts.fragment != nil) return nil;
    if (parts.port && (parts.port.integerValue < 1 || parts.port.integerValue > 65535)) return nil;
    NSString *path = parts.path ?: @"";
    for (NSString *component in [path componentsSeparatedByString:@"/"]) {
        if ([component isEqualToString:@"."] || [component isEqualToString:@".."]) return nil;
    }
    if ([path containsString:@"//"]) return nil;
    while ([path hasSuffix:@"/"] && path.length) path = [path substringToIndex:path.length-1];
    if ([path hasSuffix:@"/1/submit-listens"] || [path hasSuffix:@"/1/validate-token"] || [path hasSuffix:@"/1"]) return nil;
    parts.scheme = @"https";
    parts.host = parts.host.lowercaseString;
    parts.path = [path stringByAppendingString:@"/"];
    return parts.URL.absoluteString;
}
static inline BOOL OKListenToken(NSString *token) {
    return [token isKindOfClass:NSString.class] && token.length > 0 && [token rangeOfCharacterFromSet:NSCharacterSet.whitespaceAndNewlineCharacterSet].location == NSNotFound && [token rangeOfCharacterFromSet:NSCharacterSet.controlCharacterSet].location == NSNotFound;
}
static inline NSString *OKListenService(void) {
    return [NSString stringWithFormat:@"%@ - ListenBrainz compatible", NSBundle.mainBundle.infoDictionary[@"CFBundleName"]];
}
static inline NSDictionary *OKListenDecode(NSString *stored) {
    if (!stored.length) return nil;
    id value = [NSJSONSerialization JSONObjectWithData:[stored dataUsingEncoding:NSUTF8StringEncoding] options:0 error:NULL];
    if (![value isKindOfClass:NSDictionary.class]) return nil;
    NSString *root = OKListenRoot(value[@"root"]);
    if (!root || !OKListenToken(value[@"token"])) return nil;
    return @{@"root":root, @"token":value[@"token"]};
}
static inline NSDictionary *OKListenAccount(void) {
    return OKListenDecode([SAMKeychain passwordForService:OKListenService() account:@"defaultAccount"]);
}
static inline NSDictionary *OKListenPayload(NSString *title, NSString *artist, NSString *album, BOOL scrobble, NSTimeInterval time) {
    if (![title isKindOfClass:NSString.class] || !title.length || ![artist isKindOfClass:NSString.class] || !artist.length) return nil;
    if (![album isKindOfClass:NSString.class]) album = @"";
    NSMutableDictionary *listen = [@{@"track_metadata":@{@"artist_name":artist, @"track_name":title, @"release_name":album ?: @""}} mutableCopy];
    if (scrobble) listen[@"listened_at"] = @((long long)time);
    return @{@"listen_type":scrobble ? @"single" : @"playing_now", @"payload":@[listen]};
}
