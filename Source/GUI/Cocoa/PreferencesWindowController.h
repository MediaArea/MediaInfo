/*  Copyright (c) MediaArea.net SARL. All Rights Reserved.
 *
 *  Use of this source code is governed by a BSD-style license that can
 *  be found in the License.html file in the root of the source tree.
 */

//  Created by Maxim Pozdeev on 10.04.12.

#import <Cocoa/Cocoa.h>

extern NSString * const EbuQcCardsDidChangeNotification;

@interface PreferencesWindowController : NSWindowController {
    IBOutlet NSTabView *tabView;
    IBOutlet NSTextField *languageLabel;
    IBOutlet NSPopUpButton *langsCombo;
    IBOutlet NSTextField *languageRestartLabel;
    IBOutlet NSTextField *viewLabel;
    IBOutlet NSTextField *premiumFeatureLabel;
    IBOutlet NSPopUpButton *viewCombo;
    IBOutlet NSTextField *textSizeLabel;
    IBOutlet NSPopUpButton *textSizeCombo;
    IBOutlet NSButton *graphAdmShowTrackUIDs;
    IBOutlet NSButton *graphAdmShowChannelFormats;
    IBOutlet NSButton *subscribeButton;
    IBOutlet NSPopUpButton *displayCaptionsCombo;
    IBOutlet NSButton *ebuQcCards;
    NSMutableArray *observers;
}


+ (PreferencesWindowController*)controller;
-(void)show;

@end
