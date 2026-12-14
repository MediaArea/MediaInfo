/*  Copyright (c) MediaArea.net SARL. All Rights Reserved.
 *
 *  Use of this source code is governed by a BSD-style license that can
 *  be found in the License.html file in the root of the source tree.
 */

//  Created by Max Pozdeev on 07.02.12.

#import <Cocoa/Cocoa.h>
#import "oMediaInfoList.h"
#import "HyperlinkButton.h"
#import "WebKitView.h"
#import "TreeView.h"
#import "CompareView.h"

typedef enum { Kind_Text, Kind_HTML, Kind_CSV, Kind_Graph_Svg, Kind_OutputFormat } ViewMenu_Kind;

@interface MyWindowController : NSWindowController {

    IBOutlet NSPopUpButton *comboBox;
    IBOutlet NSArrayController *comboController;
    IBOutlet NSTabView *tabs;
    IBOutlet NSBox *hline;
    IBOutlet NSSegmentedControl *tabSelector;
    IBOutlet TreeView *treeView;
    IBOutlet NSTextView *textField;
    IBOutlet WebKitView *htmlField;
    IBOutlet NSMenu *otherViewsMenu;
    IBOutlet NSView *formatSelectionAccView;
    IBOutlet NSPopUpButton *exportFormatButton;
    IBOutlet NSTextField *easyGeneralTextLeft;
    IBOutlet NSTextField *easyGeneralTextRight;
    IBOutlet NSBox *easyGeneralBox;
    IBOutlet NSBox *easyStreamsBox;
    IBOutlet HyperlinkButton *easyGeneralLinkButton;
    IBOutlet NSArrayController *easyStreamsController;
    IBOutlet NSTableView *easyTable;
    IBOutlet CompareView *compareView;
    IBOutlet NSSegmentedControl *subscribeButton;
    IBOutlet NSToolbarItem *subscribeButtonItem;
    IBOutlet NSToolbar *mainToolbar;
    IBOutlet NSButton *footerButton;
    IBOutlet NSLayoutConstraint *tabsViewTopConstraint;
    IBOutlet NSLayoutConstraint *tabsViewBottomConstraint;
    oMediaInfoList *mediaList;
    NSInteger selectedFileIndex;

    ViewMenu_Kind _lastTextKind;
    NSString *_lastOutputFormat;
    NSSavePanel *_exportSavePanel;
    BOOL fileSelectorIsHidden;
    BOOL footerButtonIsHidden;
    BOOL subscriptionEnabled;
    CGFloat easyTextSizeExtraHeight;

    NSMutableArray *observers;
};

//@property (assign) NSInteger selectedFileIndex;

-(IBAction)openFile:(id)sender;
-(IBAction)clickOnViewSelector:(id)sender;
-(IBAction)selectEasyTab:(id)sender;
-(IBAction)selectTreeTab:(id)sender;
-(IBAction)selectTextTab:(id)sender;
-(IBAction)selectCompareTab:(id)sender;

-(void)_selectViewOFKind:(ViewMenu_Kind)_kind;
-(IBAction)selectViewHTML:(id)sender;
-(IBAction)selectViewOutputFormat:(id)sender;
-(void)selectViewOutputFormatNamed:(NSString*)name;
-(IBAction)selectViewGraph_Svg:(id)sender;

-(IBAction)export:(id)sender;
-(IBAction)changeExportFormat:(id)sender;

-(NSInteger)selectedFileIndex;
-(void)setSelectedFileIndex:(NSInteger)index;
- (IBAction)showConformanceInfo:(id)sender;

-(void)enableSubscription;
-(void)processFiles:(NSArray *)URLs;
-(void)showFileAtIndex:(NSUInteger)index;
-(void)updateEasyTabWithFileAtIndex:(NSUInteger)index;
-(void)updateTextTabWithFileAtIndex:(NSUInteger)index;
-(void)_updateTextTabWithContentOfAttributedTextAtIndex:(NSUInteger)index;
-(void)_updateTextTabWithContentOfSimpleTextAtIndex:(NSUInteger)index;
-(void)closeFileAtIndex:(NSUInteger)index;
-(IBAction)selectNextTab:(id)sender;
-(IBAction)selectPreviousTab:(id)sender;
-(IBAction)closeFile:(id)sender;
-(IBAction)closeAllFiles:(id)sender;
-(IBAction)advancedMode:(id)sender;
@end
