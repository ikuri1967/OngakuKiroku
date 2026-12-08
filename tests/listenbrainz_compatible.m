#import <Foundation/Foundation.h>
#import "ListenBrainzCompatible.h"
#define CHECK(x) do { if (!(x)) { NSLog(@"FAIL line %d: %s", __LINE__, #x); return 1; } } while (0)
int main(void) { @autoreleasepool {
    CHECK([OKListenRoot(@" https://example.org/MyLast.fm/api ") isEqual:@"https://example.org/MyLast.fm/api/"]);
    CHECK([OKListenRoot(@"https://example.org/") isEqual:@"https://example.org/"]);
    CHECK([OKListenRoot(@"https://example.org:8443/api/") isEqual:@"https://example.org:8443/api/"]);
    for (NSString *bad in @[@"", @"http://example.org/", @"https://", @"https://user:pass@example.org/", @"https://example.org/?x=1", @"https://example.org/#x", @"https://example.org/a/../b", @"https://example.org/%2f", @"https://example.org/1/submit-listens", @"https://example.org/1/validate-token", @"https://example.org/1", @"https://example.org//api", @"https://example.org/a b"]) CHECK(OKListenRoot(bad)==nil);
    CHECK(!OKListenToken(@"")); CHECK(!OKListenToken(@"a b")); CHECK(!OKListenToken(@"a\nb"));
    CHECK(OKListenDecode(@"not json")==nil); CHECK(OKListenDecode(@"{\"root\":\"http://example.org/\",\"token\":\"abc\"}")==nil);
    NSDictionary *account=OKListenDecode(@"{\"root\":\"https://example.org/api\",\"token\":\"abc\"}");
    CHECK([account[@"root"] isEqual:@"https://example.org/api/"]); CHECK([account[@"token"] isEqual:@"abc"]);
    NSDictionary *single=OKListenPayload(@"曲",@"歌手",nil,YES,1234.9);
    CHECK([single[@"listen_type"] isEqual:@"single"]); CHECK([single[@"payload"][0][@"listened_at"] isEqual:@1234]); CHECK([single[@"payload"][0][@"track_metadata"][@"release_name"] isEqual:@""]);
    NSDictionary *now=OKListenPayload(@"曲",@"歌手",@"アルバム",NO,1234.9);
    CHECK([now[@"listen_type"] isEqual:@"playing_now"]); CHECK(now[@"payload"][0][@"listened_at"]==nil); CHECK([now[@"payload"][0][@"track_metadata"][@"release_name"] isEqual:@"アルバム"]);
    CHECK(OKListenPayload(nil,@"artist",nil,YES,1234)==nil);
    CHECK(OKListenPayload(@"title",@"",nil,YES,1234)==nil);
    NSLog(@"PASS: API URL, token, account and payload tests"); return 0;
} }
