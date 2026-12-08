//
//  GeneralPreferenceController.m
//  OngakuKiroku
//
//  Created by 千代田桃 on 2/5/21.
//  Copyright © 2021 Moy IT Solutions. All rights reserved.
//

#import "GeneralPreferenceController.h"
#import "NSBundle+LoginItem.h"
#import "AppDelegate.h"
#import <SAMKeychain/SAMKeychain.h>
#import "ListenBrainzCompatible.h"

@interface GeneralPreferenceController ()

@end

@implementation GeneralPreferenceController
- (instancetype)init
{
    return [super initWithNibName:@"GeneralPreferenceView" bundle:nil];
}

- (NSString *)viewIdentifier
{
    return @"GeneralPreferences";
}

- (NSImage *)toolbarItemImage
{
    return [NSImage imageNamed:NSImageNamePreferencesGeneral];
}

- (NSString *)toolbarItemLabel
{
    return NSLocalizedString(@"General", @"Toolbar item name for the General preference pane");
}

- (IBAction)toggleLaunchAtStartup:(id)sender {
    [self toggleLaunchAtStartup];
}
- (void)toggleLaunchAtStartup {
    if ([NSBundle.mainBundle isLoginItem]) {
        [NSBundle.mainBundle removeFromLoginItems];
    }
    else{
        [NSBundle.mainBundle addToLoginItems];
    }
}

- (void)viewDidLoad {
    [super viewDidLoad];
    // Do view setup here.
    _startatlogin.state = [NSBundle.mainBundle isLoginItem];
    [self setAccountButtonState];
}

- (IBAction)setObserver:(id)sender {
    [(AppDelegate *)NSApplication.sharedApplication.delegate setObserver];
}

- (void)setAccountButtonState {
    bool accountsexist = [self hasAPIKey];
    _saveButton.enabled = !accountsexist;
    _apikey.enabled = !accountsexist;
    _clearButton.enabled = accountsexist;
    if (accountsexist) {
        _apikey.stringValue = [SAMKeychain passwordForService:[NSString stringWithFormat:@"%@", NSBundle.mainBundle.infoDictionary[@"CFBundleName"]] account:@"defaultAccount"];
    }
    else {
        _apikey.stringValue = @"";
    }
    NSDictionary *account = OKListenAccount();
    BOOL laccountsexist = account != nil;
    _lsaveButton.enabled = !laccountsexist;
    _lapikey.enabled = !laccountsexist;
    _lserverurl.enabled = !laccountsexist;
    _lclearButton.enabled = laccountsexist;
    _lserverurl.stringValue = account[@"root"] ?: @"";
    _lapikey.stringValue = @"";
}

- (bool)hasAPIKey {
    NSArray *accounts = [SAMKeychain accountsForService:[NSString stringWithFormat:@"%@", NSBundle.mainBundle.infoDictionary[@"CFBundleName"]]];
    return accounts.count > 0;
}

- (void)saveAccountToKeychain:(NSString *)apiKey {
    if (_apikey.stringValue.length == 0) {
        [self showsheetmessage:@"Invalid API Key" explaination:@"Please specify a valid API key and try again" window:self.view.window];
        return;
    }
    [SAMKeychain setPassword:apiKey forService:[NSString stringWithFormat:@"%@", NSBundle.mainBundle.infoDictionary[@"CFBundleName"]] account:@"defaultAccount"];
    [self setAccountButtonState];
}
- (void)removeAccountFromKeychain {
    [SAMKeychain deletePasswordForService:[NSString stringWithFormat:@"%@", NSBundle.mainBundle.infoDictionary[@"CFBundleName"]] account:@"defaultAccount"];
    [self setAccountButtonState];
}

- (IBAction)saveAccount:(id)sender {
    [self saveAccountToKeychain:_apikey.stringValue];
}

- (IBAction)clearAccount:(id)sender {
    [self removeAccountFromKeychain];
}

- (IBAction)savelAccount:(id)sender {
    if (OKListenAccount()) return;
    NSString *root = OKListenRoot(_lserverurl.stringValue);
    NSString *token = [_lapikey.stringValue stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
    if (!root || !OKListenToken(token)) {
        [self showsheetmessage:@"Invalid API settings" explaination:@"Enter an HTTPS API root and a valid API key." window:self.view.window];
        return;
    }
    NSData *data = [NSJSONSerialization dataWithJSONObject:@{@"root":root, @"token":token} options:0 error:NULL];
    NSString *stored = data ? [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding] : nil;
    if (!stored || ![SAMKeychain setPassword:stored forService:OKListenService() account:@"defaultAccount"]) {
        [self showsheetmessage:@"Keychain error" explaination:@"Could not save the API settings." window:self.view.window];
        return;
    }
    [self setAccountButtonState];
}
- (IBAction)clearlAccount:(id)sender {
    // Disable sending before removing the account. Never clear the Maloja key.
    [NSUserDefaults.standardUserDefaults setBool:NO forKey:@"enablelistenbrainz"];
    if (![SAMKeychain deletePasswordForService:OKListenService() account:@"defaultAccount"]) {
        [self showsheetmessage:@"Keychain error" explaination:@"Could not clear the API settings." window:self.view.window];
    }
    [self setAccountButtonState];
}

- (void)showsheetmessage:(NSString *)message
           explaination:(NSString *)explaination
                 window:(NSWindow *)w {
    // Set Up Prompt Message Window
    NSAlert * alert = [[NSAlert alloc] init];
    [alert addButtonWithTitle:NSLocalizedString(@"OK",nil)];
    alert.messageText = message;
    alert.informativeText = explaination;
    // Set Message type to Warning
    alert.alertStyle = 1;
    // Show as Sheet on Preference Window
    [alert beginSheetModalForWindow:w
                      modalDelegate:self
                     didEndSelector:nil
                        contextInfo:NULL];
}
@end
