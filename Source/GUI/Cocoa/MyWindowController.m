//
//  MyWindowController.m
//  MediaInfo
//
//  Created by Max Pozdeev on 07.02.12.
//  Copyright 2012-2024 MediaArea.net SARL. All rights reserved.
//

#import "MyWindowController.h"
#import "oMediaInfoList.h"
#import "MediaInfoExporter.h"
#import "SubscriptionManager.h"
#import "SubscribeWindowController.h"
#import "ProgressDialog.h"
#import "TextSize.h"
#import "PreferencesWindowController.h"

#define kEasyTabIndex 0
#define kTreeTabIndex 1
#define kTextTabIndex 2
#define kCompareTabIndex 3
#define kHTMLTabIndex 4

#define kApplicationMenuTag 10
#define kSubscribeMenuItemTag 11
#define kViewMenuTag 50
#define kOptionsMenuTag 53
#define kCompareMenuItemTag 51
#define kAdvancedMenuItemTag 52

@interface MyWindowController ()
- (void)applyTextSizeToEasyTab;
- (void)textSizeDidChange:(NSNotification *)notification;
- (void)ebuQcCardsDidChange:(NSNotification *)notification;
- (NSString *)currentInform;
- (void)addOutputFormatsToMenu:(NSMenu *)menu;
- (void)setupExportFormats;
@end

NSString* TextKindToNSString(ViewMenu_Kind kind)
{
	NSString *_ret = nil;
	switch (kind)
	{
		case Kind_HTML:			_ret = @"HTML"; break;
		case Kind_CSV:			_ret = @"CSV"; break;
		case Kind_Graph_Svg:		_ret = @"Graph_Svg"; break;
		case Kind_Text:
								_ret = @"";
		default:				break;
	}
	return _ret;
}

@implementation MyWindowController

-(void)dealloc {
	[mediaList release];
	[_lastOutputFormat release];
	[[NSNotificationCenter defaultCenter] removeObserver:self];
    for(id observer in observers) {
        [[NSNotificationCenter defaultCenter] removeObserver:observer];
    }
    [observers release];
	[super dealloc];
}

-(void)awakeFromNib {
	//make transparent background for table in easy tab
	[easyTable setBackgroundColor:[NSColor clearColor]];
	[easyGeneralLinkButton setHidden:YES];
	_lastTextKind = Kind_Text;
	_lastOutputFormat = nil;
	[self addOutputFormatsToMenu:otherViewsMenu];
	[self addOutputFormatsToMenu:[[[NSApp mainMenu] itemWithTag:kViewMenuTag] submenu]];
	[self setupExportFormats];
	[tabSelector setMenu:otherViewsMenu forSegment:tabSelector.segmentCount - 1];
	_exportSavePanel = nil;
    fileSelectorIsHidden = NO;
    footerButtonIsHidden = YES;
    subscriptionEnabled = NO;

    observers = [[NSMutableArray alloc] init];
	[[NSNotificationCenter defaultCenter] addObserver:self
											 selector:@selector(textSizeDidChange:)
												 name:TextSizeDidChangeNotification
											   object:nil];
	[[NSNotificationCenter defaultCenter] addObserver:self
											 selector:@selector(ebuQcCardsDidChange:)
												 name:EbuQcCardsDidChangeNotification
											   object:nil];

	[self applyTextSizeToEasyTab];

    [tabs setTranslatesAutoresizingMaskIntoConstraints:NO];

    if (@available(macOS 10.9, *)) {
        [subscribeButton setEnabled:YES forSegment:0];
        if([[SubscriptionManager shared] subscriptionActive]) {
            [self enableSubscription];

             NSString* defaultView = [[NSUserDefaults standardUserDefaults] stringForKey:@"defaultView"];

            if (defaultView == nil || [defaultView isEqualToString:@"Easy"])
                [self selectEasyTab:nil];
            else if ([defaultView isEqualToString:@"Tree"])
                [self selectTreeTab:nil];
            else if ([defaultView isEqualToString:@"Compare"])
                [self selectCompareTab:nil];
            else if ([defaultView isEqualToString:@"Text"])
                [self selectTextTab:nil];
            else if ([defaultView isEqualToString:@"HTML"])
                [self selectViewHTML:nil];
            else if ([defaultView isEqualToString:@"Graph_Svg"])
                [self selectViewGraph_Svg:nil];
            else {
                NSString *outputFormat = [oMediaInfoList outputFormatNamed:defaultView];
                if (outputFormat)
                    [self selectViewOutputFormatNamed:outputFormat];
            }
            }
        else {
            [observers addObject:[[NSNotificationCenter defaultCenter] addObserverForName:[SubscriptionManager subscriptionStateChangedNotification] object:[SubscriptionManager shared] queue:[NSOperationQueue mainQueue] usingBlock:^(NSNotification *notification) {
                [self enableSubscription];
                [self selectCompareTab:nil];
            }]];
        }

        NSMenu *menu = [NSApp mainMenu];
        if(menu) {
            NSMenuItem *main = [menu itemWithTag:kApplicationMenuTag];
            if(main && main.submenu) {
                NSMenuItem *item = [main.submenu itemWithTag:kSubscribeMenuItemTag];
                if(item) {
                    [item setHidden:NO];
                }
            }
        }
    }
    else {
        [tabSelector setEnabled:NO forSegment:kCompareTabIndex];
    }
}

#pragma mark -
#pragma mark GUI routines

- (IBAction)openFile:(id)sender {
	NSOpenPanel *openPanel	= [NSOpenPanel openPanel];
	[openPanel setCanChooseDirectories:YES];
	[openPanel setAllowsMultipleSelection:YES];
    if (@available(macOS 10.10, *)) {
	    [openPanel setCanDownloadUbiquitousContents:NO];
    }
	[openPanel beginSheetModalForWindow:[self window] completionHandler:^(NSInteger result){
		if(result == NSFileHandlingPanelOKButton) {
			[self processFiles:[openPanel URLs]];
		}
	}];
}


-(IBAction)clickOnViewSelector:(id)sender {
    NSSegmentedControl *control = (NSSegmentedControl *)sender;

    int index = [control selectedSegment];
    if(index == control.segmentCount - 1) {
    }
	else if(index == kCompareTabIndex) {
		[self selectCompareTab:nil];
	}
	else if(index == kTextTabIndex) {
		[self selectTextTab:nil];
	}
	else if(index == kTreeTabIndex) {
		[self selectTreeTab:nil];
	}
	else if(index == kEasyTabIndex) {
		[self selectEasyTab:nil];
	}
}

-(void)showFileSelector {
    if(fileSelectorIsHidden) {
        [comboBox setHidden:NO];
        [hline setHidden:NO];

        [tabsViewTopConstraint setConstant:42];
        fileSelectorIsHidden = NO;
    }
}

-(void)hideFileSelector {
    if(!fileSelectorIsHidden) {
        [comboBox setHidden:YES];
        [hline setHidden:YES];

        [tabsViewTopConstraint setConstant:0];
        fileSelectorIsHidden = YES;
    }
}

-(void)showFooterButton {
    if(footerButtonIsHidden) {
        [footerButton setHidden:NO];

        [tabsViewBottomConstraint setConstant:42];
        footerButtonIsHidden = NO;
    }
}

-(void)hideFooterButton {
    if(!footerButtonIsHidden) {
        [footerButton setHidden:YES];

        [tabsViewBottomConstraint setConstant:0];
        footerButtonIsHidden = YES;
    }
}

-(IBAction)selectCompareTab:(id)sender {
    if (@available(macOS 10.9, *)) {
        [self hideFileSelector];
        [tabSelector setSelectedSegment:kCompareTabIndex];

        if(mediaList) {
            [compareView setFiles:mediaList];
            [compareView reload];
        }

        [tabs selectTabViewItemAtIndex:kCompareTabIndex];
    }
}

-(IBAction)selectEasyTab:(id)sender {
    [self showFileSelector];
	[tabSelector setSelectedSegment:kEasyTabIndex];

    if(mediaList && selectedFileIndex < [mediaList count])
        [self updateEasyTabWithFileAtIndex:selectedFileIndex];

	[tabs selectTabViewItemAtIndex:kEasyTabIndex];
}

-(IBAction)selectTreeTab:(id)sender {
    [self showFileSelector];
	[tabSelector setSelectedSegment:kTreeTabIndex];

    if(mediaList) {
        [treeView setFiles:mediaList];

        if(selectedFileIndex < [mediaList count])
            [treeView setIndex:selectedFileIndex];
    }

	[tabs selectTabViewItemAtIndex:kTreeTabIndex];
}

-(IBAction)selectTextTab:(id)sender {
    [self showFileSelector];
	if (_lastTextKind != Kind_Text)
	{
		_lastTextKind = Kind_Text;
		[self updateTextTabWithFileAtIndex:selectedFileIndex];
	}
	[tabSelector setSelectedSegment:kTextTabIndex];

	if(mediaList && selectedFileIndex < [mediaList count])
		[self updateTextTabWithFileAtIndex:selectedFileIndex];

	[tabs selectTabViewItemAtIndex:kTextTabIndex];
}

-(void)_selectViewOFKind:(ViewMenu_Kind)_kind
{
    [self showFileSelector];
	_lastTextKind = _kind;
	[tabSelector setSelectedSegment:tabSelector.segmentCount - 1];
    if (_kind==Kind_HTML || _kind==Kind_Graph_Svg)
    {
        if ([[NSUserDefaults standardUserDefaults] objectForKey:@"graphAdmShowTrackUIDs"]!=nil)
        {
            BOOL value = [[NSUserDefaults standardUserDefaults] boolForKey:@"graphAdmShowTrackUIDs"];
            [oMediaInfoList setOptionStatic:@"Graph_Adm_ShowTrackUIDs" withValue:(value?@"1":@"0")];
        }

        if ([[NSUserDefaults standardUserDefaults] objectForKey:@"graphAdmShowChannelFormats"]!=nil)
        {
            BOOL value = [[NSUserDefaults standardUserDefaults] boolForKey:@"graphAdmShowChannelFormats"];
            [oMediaInfoList setOptionStatic:@"Graph_Adm_ShowChannelFormats" withValue:(value?@"1":@"0")];
        }

        [self updateHTMLTabWithFileAtIndex:selectedFileIndex];
        [tabs selectTabViewItemAtIndex:kHTMLTabIndex];
    }
    else
    {
        [self updateTextTabWithFileAtIndex:selectedFileIndex];
        [tabs selectTabViewItemAtIndex:kTextTabIndex];
    }
}

-(IBAction)selectViewHTML:(id)sender
{
    [self _selectViewOFKind:Kind_HTML];
}

-(IBAction)selectViewOutputFormat:(id)sender
{
	NSString *name = [sender representedObject];
	if (name)
		[self selectViewOutputFormatNamed:name];
}

-(void)selectViewOutputFormatNamed:(NSString*)name
{
	[_lastOutputFormat release];
	_lastOutputFormat = [name copy];
	[self _selectViewOFKind:Kind_OutputFormat];
}

-(IBAction)selectViewGraph_Svg:(id)sender
{
	[self _selectViewOFKind:Kind_Graph_Svg];
}


-(NSString*)currentInform
{
	if (_lastTextKind == Kind_OutputFormat)
		return _lastOutputFormat;
	return TextKindToNSString(_lastTextKind);
}

-(void)addOutputFormatsToMenu:(NSMenu*)menu
{
	if (!menu)
		return;

	//The application menu is shared by all windows, add the formats once
	for (NSMenuItem *item in [menu itemArray]) {
		if ([item action] == @selector(selectViewOutputFormat:))
			return;
	}

	//Library formats are inserted before Graph
	NSInteger index = [menu numberOfItems];
	for (NSInteger i = 0; i < [menu numberOfItems]; i++) {
		if ([[menu itemAtIndex:i] action] == @selector(selectViewGraph_Svg:)) {
			index = i;
			break;
		}
	}

	for (NSArray *format in [oMediaInfoList outputFormats]) {
		NSString *name = [format objectAtIndex:0];
		if ([name isEqualToString:@"Text"] || [name isEqualToString:@"HTML"])
			continue; //Already in the menu
		NSMenuItem *item = [[NSMenuItem alloc] initWithTitle:[format objectAtIndex:1] action:@selector(selectViewOutputFormat:) keyEquivalent:@""];
		[item setRepresentedObject:name];
		[menu insertItem:item atIndex:index++];
		[item release];
	}
}

-(void)setupExportFormats
{
	NSMenu *menu = [exportFormatButton menu];
	[[menu itemWithTag:0] setRepresentedObject:@"Text"];
	[[menu itemWithTag:1] setRepresentedObject:@"HTML"];
	[[menu itemWithTag:3] setRepresentedObject:@"CSV"];
	[[menu itemWithTag:5] setRepresentedObject:@"Graph_Svg"];

	//Library formats are inserted before Graph
	NSInteger index = [menu indexOfItemWithTag:5];
	if (index < 0)
		index = [menu numberOfItems];
	for (NSArray *format in [oMediaInfoList outputFormats]) {
		NSString *name = [format objectAtIndex:0];
		if ([name isEqualToString:@"Text"] || [name isEqualToString:@"HTML"])
			continue; //Already in the list
		NSMenuItem *item = [[NSMenuItem alloc] initWithTitle:[format objectAtIndex:1] action:nil keyEquivalent:@""];
		[item setTag:-1];
		[item setRepresentedObject:name];
		[menu insertItem:item atIndex:index++];
		[item release];
	}

	//Last used format, or the tag saved by older versions
	NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
	NSString *saved = [ud stringForKey:@"exportFormat"];
	if (!saved && [ud objectForKey:@"exportFormatTag"]) {
		NSArray *legacyTags = @[@"Text", @"HTML", @"XML", @"CSV", @"JSON", @"Graph_Svg", @"MPEG-7_Strict", @"MPEG-7_Relaxed", @"MPEG-7_Extended", @"PBCore_1.2", @"PBCore_2.0", @"", @"EBUCore_1.6", @"EBUCore_1.8_ps", @"EBUCore_1.8_sp", @"EBUCore_1.8_ps_JSON", @"EBUCore_1.8_sp_JSON", @"", @"", @"FIMS_1.3", @"", @"NISO_Z39.87"];
		NSInteger tag = [ud integerForKey:@"exportFormatTag"];
		if (tag >= 0 && tag < (NSInteger)[legacyTags count])
			saved = [legacyTags objectAtIndex:tag];
	}
	NSInteger selected = saved ? [exportFormatButton indexOfItemWithRepresentedObject:saved] : -1;
	[exportFormatButton selectItemAtIndex:(selected >= 0 ? selected : 0)];
}

- (NSDragOperation)draggingEntered:(id <NSDraggingInfo>)sender {
	
	return NSDragOperationCopy;
	//return NSDragOperationLink;
	//return NSDragOperationGeneric;
}


- (BOOL)performDragOperation:(id <NSDraggingInfo>)sender {
	
	NSPasteboard *pboard = [sender draggingPasteboard];
	NSDragOperation sourceDragMask = [sender draggingSourceOperationMask];
	
	if([[pboard types] containsObject:NSFilenamesPboardType]) {
		
		if(sourceDragMask & NSDragOperationCopy) {
			
			NSArray *a = [pboard propertyListForType:NSFilenamesPboardType];
			
			NSMutableArray *r = [NSMutableArray array];
			for(NSString *path in a) {
				[r addObject:[NSURL fileURLWithPath:path]];
			}
			
			[self performSelector:@selector(processFiles:) withObject:r afterDelay:0.1];
		}
	}
	
	return YES;
}


-(IBAction)changeExportFormat:(id)sender
{
	NSString *format = [[exportFormatButton selectedItem] representedObject];
	if (format)
		[[NSUserDefaults standardUserDefaults] setObject:format forKey:@"exportFormat"];

	if (!_exportSavePanel)
		return;

	NSString *extension;
	if (!format || [format isEqualToString:@"Text"])
		extension = @"txt";
	else if ([format isEqualToString:@"HTML"])
		extension = @"html";
	else if ([format isEqualToString:@"CSV"])
		extension = @"csv";
	else if ([format isEqualToString:@"Graph_Svg"])
		extension = @"svg";
	else
		extension = [oMediaInfoList outputFormatExtension:format];
	[_exportSavePanel setAllowedFileTypes:@[extension]];
}

-(IBAction)export:(id)sender {
	
	//save panel
	NSSavePanel *savePanel	= [NSSavePanel savePanel];
	_exportSavePanel = savePanel;
	
	[savePanel setCanCreateDirectories:YES];
	//[savePanel setCanSelectHiddenExtension:YES];
	[savePanel setExtensionHidden:NO];
	[savePanel setAccessoryView:formatSelectionAccView];

	[savePanel setNameFieldStringValue:@"MediaInfo.txt"];
	[self changeExportFormat:nil];
	
	[savePanel beginSheetModalForWindow:[self window] completionHandler:^(NSInteger result){
		
		if (result == NSFileHandlingPanelOKButton)
		{
			MediaInfoExporter *exporter = [[[MediaInfoExporter alloc] initWithObj:mediaList] autorelease];
			exporter.extensionHidden = [savePanel isExtensionHidden];
			
			BOOL result;
			NSString *format = [[exportFormatButton selectedItem] representedObject];
			if ([format isEqualToString:@"Text"])
				format = nil; //Text or unknown item

			if (format)
				result = [exporter exportFormat:format toUrl:savePanel.URL];
			else
				result = [exporter exportToText:savePanel.URL];
				
			if (!result)
			{
				[[NSAlert alertWithMessageText:NSLocalizedString(@"Error", @"Error header") 
								 defaultButton:nil 
							   alternateButton:nil 
								   otherButton:nil 
					 informativeTextWithFormat:NSLocalizedString(@"Can not save file", @"Error text while export")] runModal];
			}
			
			_exportSavePanel = nil;
		}
	}];
	
}

-(void)enableSubscription {
    if(subscriptionEnabled)
        return;

    NSMenu *menu = [NSApp mainMenu];
    if(menu) {
        NSMenuItem *main = [menu itemWithTag:kApplicationMenuTag];
        if(main && main.submenu) {
            NSMenuItem *item = [main.submenu itemWithTag:kSubscribeMenuItemTag];
            if(item) {
                [item setTitle:NSLocalizedString(@"Manage Subscription", @"Manage Subscription")];
            }
        }

        NSMenuItem *view = [menu itemWithTag:kViewMenuTag];
        if(view && view.submenu) {
            NSMenuItem *compare = [view.submenu itemWithTag:kCompareMenuItemTag];
            [compare setHidden:NO];
        }

        NSMenuItem *options = [menu itemWithTag:kOptionsMenuTag];
        if(options && options.submenu) {
            NSMenuItem *advanced = [options.submenu itemWithTag:kAdvancedMenuItemTag];
            [advanced setHidden:NO];
        }
    }

    if (@available(macOS 10.13, *)) {
        [tabSelector setToolTip:NSLocalizedString(@"Compare View", @"Compare View") forSegment:kCompareTabIndex];
        [subscribeButton setToolTip:NSLocalizedString(@"Manage subscription", @"Manage Subscription") forSegment:0];
    }

    NSInteger index = [[mainToolbar items] indexOfObject:subscribeButtonItem];
    if (index != NSNotFound)
        [mainToolbar removeItemAtIndex:index];

    [tabSelector setEnabled:YES forSegment:kCompareTabIndex];

    /* NSUInteger lastSegment = tabSelector.segmentCount - 1;
    NSString *segmentLabel = [tabSelector labelForSegment:lastSegment];
    NSImage *segmentImage = [tabSelector imageForSegment:lastSegment];
    NSMenu *segmentMenu = [tabSelector menuForSegment:lastSegment];
    CGFloat segmentWidth = [tabSelector widthForSegment:lastSegment];
    NSImageScaling segmentScaling = [tabSelector imageScalingForSegment:lastSegment];
    NSTextAlignment segmentAlignment = NSTextAlignmentCenter;
    NSString *segmentTooltip = nil;
    if (@available(macOS 10.13, *)) {
        segmentAlignment = [tabSelector alignmentForSegment:lastSegment];
        segmentTooltip = [tabSelector toolTipForSegment:lastSegment];
    }

    [tabSelector setLabel:@"⇆" forSegment:lastSegment];
    [tabSelector setImage:nil forSegment:lastSegment];
    [tabSelector setMenu:nil forSegment:lastSegment];
    [tabSelector setWidth:28 forSegment:lastSegment];
    [tabSelector setImageScaling:NSImageScaleProportionallyDown forSegment:lastSegment];
    if (@available(macOS 10.13, *)) {
        [tabSelector setAlignment:NSTextAlignmentCenter forSegment:lastSegment];
        [tabSelector setToolTip:@"Compare View" forSegment:lastSegment];
    }

    [tabSelector setSegmentCount:tabSelector.segmentCount + 1];
    lastSegment++;

    [tabSelector setLabel:segmentLabel forSegment:lastSegment];
    [tabSelector setImage:segmentImage forSegment:lastSegment];
    [tabSelector setMenu:segmentMenu forSegment:lastSegment];
    [tabSelector setWidth:segmentWidth forSegment:lastSegment];
    [tabSelector setImageScaling:segmentScaling forSegment:lastSegment];
    if(@available(macOS 10.13, *)) {
        [tabSelector setAlignment:segmentAlignment forSegment:lastSegment];
        [tabSelector setToolTip:segmentTooltip forSegment:lastSegment];
    } */

    subscriptionEnabled = YES;
}

#pragma mark -
#pragma mark Processing

-(void)processFiles:(NSArray *)URLs {
	
	//Process files...
	if(!mediaList)
		mediaList = [[oMediaInfoList alloc] init]; //dont care about release

	if ([[NSUserDefaults standardUserDefaults] stringForKey:@"displayCaptions"]!=nil)
	{
		NSString *value = [[NSUserDefaults standardUserDefaults] stringForKey:@"displayCaptions"];
		[mediaList setOption:@"File_DisplayCaptions" withValue:value];
	}

	NSInteger oldCount = [mediaList count];

	if([URLs count]==1 && [[NSFileManager defaultManager] fileExistsAtPath:[URLs[0] path]]) {
		if(![mediaList openFiles:URLs]) {
			//Report about some error while opening?
			[[NSAlert alertWithMessageText:NSLocalizedString(@"Error", @"Error header")
				defaultButton:nil
				alternateButton:nil
				otherButton:nil
				informativeTextWithFormat:NSLocalizedString(@"Can not open file(s)", @"Error text while open")] runModal];
		}
	}
	else {
		ProgressDialog *wc = [[ProgressDialog alloc] initWithWindowNibName:@"ProgressDialog"];
		[wc setItems:URLs];
		[wc setMediaList:mediaList];

		[NSApp runModalForWindow:wc.window];
		[wc.window close];
		wc = nil;
	}

	if([mediaList count]>oldCount) {
		//Update GUI
		NSArray *files = [mediaList files];
		NSUInteger max = [files count];
		NSMutableArray *array = [NSMutableArray array];

		for(NSUInteger i=0; i<max; i++) {
			NSDictionary *listElement = [NSDictionary dictionaryWithObjectsAndKeys:
										 [files objectAtIndex:i], @"value",
										 [files objectAtIndex:i], @"title",
										 nil];
			
			[array addObject:listElement];
		}

		[comboController setContent:array];

		if ([tabs indexOfTabViewItem:tabs.selectedTabViewItem] == kCompareTabIndex)
			[compareView setFiles:mediaList];

		if ([tabs indexOfTabViewItem:tabs.selectedTabViewItem] == kTreeTabIndex)
			[treeView setFiles:mediaList];

		//display first added file
		[self setSelectedFileIndex:oldCount];
		[comboController setSelectionIndex:oldCount];
	}
}


-(void)showFileAtIndex:(NSUInteger)index {
	// Easy view
	if ([tabs indexOfTabViewItem:tabs.selectedTabViewItem] == kEasyTabIndex)
		[self updateEasyTabWithFileAtIndex:index];

	//Text View
	if ([tabs indexOfTabViewItem:tabs.selectedTabViewItem] == kTextTabIndex)
		[self updateTextTabWithFileAtIndex:index];

	//HTML View
	if ([tabs indexOfTabViewItem:tabs.selectedTabViewItem] == kHTMLTabIndex)
		[self updateHTMLTabWithFileAtIndex:index];

	//tree view
	if ([tabs indexOfTabViewItem:tabs.selectedTabViewItem] == kTreeTabIndex)
		[treeView setIndex:index];

	// compare view
	if ([tabs indexOfTabViewItem:tabs.selectedTabViewItem] == kCompareTabIndex)
		[compareView reload];

	//recent items
	NSString *filename = [mediaList filenameAtIndex:index];
	[[NSDocumentController sharedDocumentController] noteNewRecentDocumentURL:[NSURL fileURLWithPath:filename]];

    // Conformance button
    NSUInteger audioCount=[mediaList numberOFStreamsAtIndex:index ofStreamKind:oMediaInfoStream_Audio];
    BOOL display=NO;
    for (NSUInteger pos = 0; pos < audioCount; pos++)
    {
        if ([[mediaList GetAtIndex:index streamKind:oMediaInfoStream_Audio streamNumber:pos parameter:@"ConformanceErrors"] isNotEqualTo:@""] ||
            [[mediaList GetAtIndex:index streamKind:oMediaInfoStream_Audio streamNumber:pos parameter:@"ConformanceWarnings"] isNotEqualTo:@""])
        {
            display=YES;
            break;
        }
    }

    if (display)
        [self showFooterButton];
    else
        [self hideFooterButton];
}


-(void)updateEasyTabWithFileAtIndex:(NSUInteger)index {
	
	NSMutableArray *generalLeft = [NSMutableArray array];
	NSMutableArray *streamsContent = [NSMutableArray array];
	
	//left side of general
	
	[mediaList setOption:@"Inform" withValue:@"Summary"];
	NSString *generalInfo = [mediaList GetAtIndex:index streamKind:oMediaInfoStream_General streamNumber:0 parameter:@"Inform"];
	[mediaList setOption:@"Inform" withValue:@""];
	
	[generalLeft addObject:generalInfo];
	
	//url for general
	NSString *generalUrlStr = [mediaList GetAtIndex:index streamKind:oMediaInfoStream_General streamNumber:0 parameter:@"CodecID/Url"];
	if([generalUrlStr isEqualToString:@""])
		generalUrlStr = [mediaList GetAtIndex:index streamKind:oMediaInfoStream_General streamNumber:0 parameter:@"Format/Url"];
	
	if(![generalUrlStr isEqualToString:@""]) {
		[easyGeneralLinkButton setActionUrl:[NSURL URLWithString:generalUrlStr]];
		[easyGeneralLinkButton setHidden:NO];
	}
	else {
		[easyGeneralLinkButton setHidden:YES];
	}
	
	//streams
	
	oMediaInfoStream kinds[6] = {oMediaInfoStream_Video, oMediaInfoStream_Audio, oMediaInfoStream_Text,
								oMediaInfoStream_Menu, oMediaInfoStream_Chapters, oMediaInfoStream_Image};
	
	for(int i=0; i<6; i++) {
		
		NSInteger numberOfStreams = [mediaList numberOFStreamsAtIndex:index ofStreamKind:kinds[i]];
		NSString *streamName = [mediaList GetAtIndex:index streamKind:kinds[i] streamNumber:0 parameter:@"StreamKind"];
		
		if(numberOfStreams > 0) {

			NSString *streamFormatListParameter = [streamName stringByAppendingString:@"_Format_WithHint_List"];
			NSString *hint = [mediaList GetAtIndex:index streamKind:oMediaInfoStream_General streamNumber:0 parameter:streamFormatListParameter];
			
			if(kinds[i] != oMediaInfoStream_Chapters && kinds[i] != oMediaInfoStream_Image) { //skip Chapters and Image streams in general box
				[generalLeft addObject:[NSString stringWithFormat:@"%ld %@ stream%@: %@", (long)numberOfStreams, streamName, numberOfStreams>1?@"s":@"", hint]];
			}
			
			for(int streamNum=0; streamNum<numberOfStreams; streamNum++) {
				
				NSString *contentHeader = numberOfStreams > 1 ? [NSString stringWithFormat:@"%@ #%ld:", streamName, (long)streamNum+1] : [streamName stringByAppendingString:@":"];
				
				
				[mediaList setOption:@"Inform" withValue:@"Summary"];
				NSString *streamInfo = [mediaList GetAtIndex:index streamKind:kinds[i] streamNumber:streamNum parameter:@"Inform"];
				[mediaList setOption:@"Inform" withValue:@""];
				
				NSString *streamTitle = [mediaList GetAtIndex:index streamKind:kinds[i] streamNumber:streamNum parameter:@"Title"];
				
				NSString *contentValue = [streamTitle isEqualToString:@""] ? streamInfo : [NSString stringWithFormat:@"%@\n%@", streamInfo, streamTitle];
				
				[streamsContent addObject:[NSDictionary dictionaryWithObjectsAndKeys:
										   contentHeader,@"header",
										   contentValue,@"value",
										   nil]];
			}

		}
		else {
			[generalLeft addObject:@""]; //empty line like in original MI
		}
	}
	
	[easyGeneralTextLeft setStringValue:[generalLeft componentsJoinedByString:@"\n"]];
	[easyGeneralTextRight setStringValue:[mediaList generalTagsAtIndex:index limit:5]];
	[easyStreamsController setContent:streamsContent];
	[self applyTextSizeToEasyTab];

}

- (void)applyTextSizeToEasyTab {
	[easyGeneralTextLeft setFont:UserTextFont()];
	[easyGeneralTextRight setFont:UserTextFont()];
	[easyGeneralTextLeft.cell setWraps:YES];
	[easyGeneralTextRight.cell setWraps:YES];
	[easyGeneralBox setTitleFont:UserTextFont()];
	[easyStreamsBox setTitleFont:UserTextFont()];

	[easyGeneralLinkButton applyTextFont:UserTextFont()];
	NSRect linkFrame = easyGeneralLinkButton.frame;
	linkFrame.size.height += 4;

	CGFloat baseContentHeight = NSHeight(easyGeneralBox.contentView.bounds) - easyTextSizeExtraHeight;
	CGFloat requiredContentHeight = 14 + NSHeight(linkFrame) + 8 + NSHeight(easyGeneralTextLeft.frame) + 11;
	CGFloat desiredExtraHeight = MAX(0, requiredContentHeight - baseContentHeight);
	CGFloat heightDelta = desiredExtraHeight - easyTextSizeExtraHeight;

	NSRect generalBoxFrame = easyGeneralBox.frame;
	generalBoxFrame.size.height += heightDelta;
	generalBoxFrame.origin.y -= heightDelta;
	easyGeneralBox.frame = generalBoxFrame;

	NSRect streamsBoxFrame = easyStreamsBox.frame;
	streamsBoxFrame.size.height -= heightDelta;
	easyStreamsBox.frame = streamsBoxFrame;
	easyTextSizeExtraHeight = desiredExtraHeight;

	CGFloat contentHeight = baseContentHeight + desiredExtraHeight;
	NSRect leftTextFrame = easyGeneralTextLeft.frame;
	leftTextFrame.origin.y = contentHeight - 11 - NSHeight(leftTextFrame);
	easyGeneralTextLeft.frame = leftTextFrame;

	NSRect rightTextFrame = easyGeneralTextRight.frame;
	rightTextFrame.origin.y = contentHeight - 11 - NSHeight(rightTextFrame);
	easyGeneralTextRight.frame = rightTextFrame;

	linkFrame.origin.x = NSMidX(easyGeneralLinkButton.superview.bounds) - NSWidth(linkFrame) / 2;
	linkFrame.origin.y = 14;
	easyGeneralLinkButton.frame = linkFrame;

	NSUInteger columnIndex = 0;
	for (NSTableColumn *column in [easyTable tableColumns]) {
		NSCell *cell = [column dataCell];
		[cell setFont:columnIndex == 0 ? BoldUserTextFont() : UserTextFont()];
		[cell setWraps:YES];
		columnIndex++;
	}
	ApplyTableHeaderFont(easyTable);

	[easyTable reloadData];
	[easyTable noteHeightOfRowsWithIndexesChanged:[NSIndexSet indexSetWithIndexesInRange:NSMakeRange(0, [easyTable numberOfRows])]];
}

-(void)updateHTMLTabWithFileAtIndex:(NSUInteger)index
{
    if (_lastTextKind!=Kind_HTML && _lastTextKind!=Kind_Graph_Svg)
        return;

    NSString *_inform = [self currentInform];
    [mediaList setOption:@"Inform" withValue:_inform];

    NSString *html=[mediaList informAtIndex:index];
    if (_lastTextKind==Kind_Graph_Svg)
    {
        NSRange range = [html rangeOfString:@"<svg"];
        if (range.length)
            html=[html substringFromIndex:range.location];
        
        NSString *path = [[NSBundle mainBundle] pathForResource:@"/Plugin/Graph/Template" ofType:@"html"];
        NSString *template = [NSString stringWithContentsOfFile:path encoding:NSUTF8StringEncoding error:NULL];
        html=[template stringByReplacingOccurrencesOfString:@"@SVG@" withString:html];
    }
    CGFloat textScale = _lastTextKind == Kind_HTML ? TextSizeFactor() : 1.0;
    [htmlField setContent:html scale:textScale];
    [mediaList setOption:@"Inform" withValue:@""];
}

-(void)updateTextTabWithFileAtIndex:(NSUInteger)index
{
	NSString *_inform = [self currentInform];
	if (!_inform)
	{
		[mediaList setOption:@"Inform" withValue:@""];
		[self _updateTextTabWithContentOfAttributedTextAtIndex:index];
	}
	else
	{
		[mediaList setOption:@"Inform" withValue:_inform];
		[self _updateTextTabWithContentOfSimpleTextAtIndex:index];
		[mediaList setOption:@"Inform" withValue:@""];
	}
}

-(void)_updateTextTabWithContentOfAttributedTextAtIndex:(NSUInteger)index
{
	NSString *info = [mediaList informAtIndex:index];
	if (!info) return;
	
	//prepare font attributes for text view
	
	NSFont *normalFont = UserTextFont();
	NSFontManager *fontManager = [NSFontManager sharedFontManager];
	NSFont *boldFont = [fontManager convertFont:normalFont
									toHaveTrait:NSBoldFontMask];
	
	NSDictionary *normalAttr = [NSDictionary dictionaryWithObjectsAndKeys:
								normalFont, NSFontAttributeName,
                                NSColor.textColor, NSForegroundColorAttributeName,
								nil];
	NSDictionary *boldAttr = [NSDictionary dictionaryWithObjectsAndKeys:
							  boldFont, NSFontAttributeName,
                              NSColor.textColor, NSForegroundColorAttributeName,
							  nil];
	
	//go
	
	
	NSArray *array = [info componentsSeparatedByString:@"\n"];
	NSInteger max = [array count];
	if (max == 1)
	{
		array = [info componentsSeparatedByString:@"\r"];
		max = [array count];
	}
	
	NSMutableArray *textArray = [NSMutableArray array];
	
	for(NSInteger i=0; i<max; i++)
	{
		NSString *tmp = [array objectAtIndex:i];
		if([tmp isEqualToString:@""]) continue;
		
		NSArray *a = [tmp componentsSeparatedByString:@" : "];
		
		NSAttributedString *strToAdd = nil;
		
		if(2 == [a count])
		{
			NSString *name = [[a objectAtIndex:0] stringByTrimmingCharactersInSet: [NSCharacterSet whitespaceAndNewlineCharacterSet]];
			NSString *value = [[a objectAtIndex:1] stringByTrimmingCharactersInSet: [NSCharacterSet whitespaceAndNewlineCharacterSet]];
			
			strToAdd = [[NSAttributedString alloc] initWithString:[NSString stringWithFormat:@"\n%@ : %@", name, value]
													   attributes:normalAttr];
			
		}
		else
		{
			NSString *prefix = (i>0 ? @"\n\n" : @"");
			strToAdd = [[NSAttributedString alloc] initWithString:[NSString stringWithFormat:@"%@%@",prefix,tmp]
													   attributes:boldAttr];
		}
		
		[textArray addObject:strToAdd];
		[strToAdd release];
	}
	
	//text view example
	//to disable word-wrapping see http://snipplr.com/view/2676/
	
	NSMutableAttributedString *attrStr = [[NSMutableAttributedString alloc] initWithString:@""];
	
	max = [textArray count];
	for(NSInteger i=0; i<max; i++) {
		[attrStr appendAttributedString:[textArray objectAtIndex:i]];
	}
	
	[[textField textStorage] setAttributedString:attrStr];
	[attrStr release];
}


-(void)_updateTextTabWithContentOfSimpleTextAtIndex:(NSUInteger)index
{
	NSString *info = [mediaList informAtIndex:index];
	if (!info) return;
	
	//prepare font attributes for text view

	NSFont *normalFont = FixedPitchTextFont();
	
	NSDictionary *normalAttr = [NSDictionary dictionaryWithObjectsAndKeys:
								normalFont, NSFontAttributeName, NSColor.textColor, NSForegroundColorAttributeName,
								nil];

	
	//fix \r and \n
	NSArray *array = [info componentsSeparatedByString:@"\n"];
	if (array.count == 1)
		array = [info componentsSeparatedByString:@"\r"];
	
	NSAttributedString *as = [[NSAttributedString alloc] initWithString:[array componentsJoinedByString:@"\n"]
															 attributes:normalAttr];
	

	[textField.textStorage setAttributedString:as];
	[as release];
}

- (void)ebuQcCardsDidChange:(NSNotification *)notification {
	if (!mediaList || selectedFileIndex >= [mediaList count])
		return;

	if ([tabs indexOfTabViewItem:tabs.selectedTabViewItem] == kHTMLTabIndex && _lastTextKind == Kind_HTML)
		[self updateHTMLTabWithFileAtIndex:selectedFileIndex];
}

- (void)textSizeDidChange:(NSNotification *)notification {
	if (!mediaList || selectedFileIndex >= [mediaList count])
		return;

	NSInteger selectedTab = [tabs indexOfTabViewItem:tabs.selectedTabViewItem];
	if (selectedTab == kEasyTabIndex)
		[self updateEasyTabWithFileAtIndex:selectedFileIndex];
	else if (selectedTab == kTreeTabIndex)
		[treeView setIndex:selectedFileIndex];
	else if (selectedTab == kTextTabIndex)
		[self updateTextTabWithFileAtIndex:selectedFileIndex];
	else if (selectedTab == kCompareTabIndex)
		[compareView reload];
	else if (selectedTab == kHTMLTabIndex)
		[self updateHTMLTabWithFileAtIndex:selectedFileIndex];
}


#pragma mark -
#pragma mark comboController friends

-(NSInteger)selectedFileIndex {
	return selectedFileIndex;
}

-(void)setSelectedFileIndex:(NSInteger)index {
	selectedFileIndex = index;
	[self showFileAtIndex:index];
}


#pragma mark -
#pragma mark delegates of <NSWindowDelegate> 
- (void)windowWillClose:(NSNotification *)notification {
	[self release];
}

#pragma mark -
#pragma mark menu delegates

- (BOOL)validateMenuItem:(NSMenuItem *)menuItem {

	SEL action = [menuItem action];

    if(action == @selector(selectEasyTab:)) {
        [menuItem setState: ([tabs indexOfTabViewItem:tabs.selectedTabViewItem] == kEasyTabIndex ? NSOnState : NSOffState)];
    }
    else if(action == @selector(selectTreeTab:)) {
		[menuItem setState: ([tabs indexOfTabViewItem:tabs.selectedTabViewItem] == kTreeTabIndex ? NSOnState : NSOffState)];
	}
	else if(action == @selector(selectTextTab:)) {
		BOOL state = [tabs indexOfTabViewItem:tabs.selectedTabViewItem] == kTextTabIndex && _lastTextKind == Kind_Text ? YES : NO;
		[menuItem setState: (state ? NSOnState : NSOffState)];
	}
    else if(action == @selector(selectCompareTab:)) {
		[menuItem setState: ([tabs indexOfTabViewItem:tabs.selectedTabViewItem] == kCompareTabIndex ? NSOnState : NSOffState)];
	}
    else if(action == @selector(selectViewHTML:)) {
        BOOL state = [tabs indexOfTabViewItem:tabs.selectedTabViewItem] == kHTMLTabIndex && _lastTextKind == Kind_HTML ? YES : NO;
        [menuItem setState: (state ? NSOnState : NSOffState)];
    }
	else if(action == @selector(selectViewGraph_Svg:)) {
		BOOL state = [tabs indexOfTabViewItem:tabs.selectedTabViewItem] == kTextTabIndex && _lastTextKind == Kind_Graph_Svg ? YES : NO;
		[menuItem setState: (state ? NSOnState : NSOffState)];
	}
	else if(action == @selector(selectViewOutputFormat:)) {
		BOOL state = [tabs indexOfTabViewItem:tabs.selectedTabViewItem] == kTextTabIndex && _lastTextKind == Kind_OutputFormat && [_lastOutputFormat isEqualToString:[menuItem representedObject]] ? YES : NO;
		[menuItem setState: (state ? NSOnState : NSOffState)];
	}
	else if(action == @selector(export:)) {
		return (mediaList != nil); //be careful if it's in background processing
	}
    else if(action == @selector(selectNextTab:)) {
        return mediaList && [tabs indexOfTabViewItem:tabs.selectedTabViewItem] != kCompareTabIndex && [mediaList count] && selectedFileIndex < [mediaList count] - 1;
    }
    else if(action == @selector(selectPreviousTab:)) {
        return mediaList && [tabs indexOfTabViewItem:tabs.selectedTabViewItem] != kCompareTabIndex && [mediaList count] && selectedFileIndex > 0;
    }
    else if(action == @selector(closeFile:) || action == @selector(closeAllFiles:)) {
        if(action == @selector(closeFile:) && [tabs indexOfTabViewItem:tabs.selectedTabViewItem] == kCompareTabIndex)
            return mediaList && compareView.selectedIndex > 0 && compareView.selectedIndex - 1 < [mediaList count];

        return mediaList && [mediaList count];
    }

	return YES;
}

-(void)closeFileAtIndex:(NSUInteger)index {
    if(mediaList && index < [mediaList count]) {
        NSUInteger oldSelectedFileIndex = selectedFileIndex;
        NSUInteger oldComboControllerIndex = [comboController selectionIndex];

        NSUInteger newSelectedFileIndex = oldSelectedFileIndex;
        NSUInteger newComboControllerIndex = oldComboControllerIndex;

        if((selectedFileIndex > 0) && ((index < selectedFileIndex) || (index == selectedFileIndex && index == [mediaList count] - 1))) {
            newSelectedFileIndex = oldSelectedFileIndex - 1;
            newComboControllerIndex = oldComboControllerIndex - 1;
        }

        NSMutableArray* array = [comboController content];
        [array removeObjectAtIndex:index];
        [comboController setContent:array];

        [mediaList closeAtIndex:index];

        [comboController setSelectionIndex:newComboControllerIndex];
        [self setSelectedFileIndex:newSelectedFileIndex];
    }
}

-(IBAction)selectNextTab:(id)sender {
    if(mediaList && [tabs indexOfTabViewItem:tabs.selectedTabViewItem] != kCompareTabIndex && [mediaList count] && selectedFileIndex < [mediaList count] - 1) {
        [comboController selectNext:nil];
        [self setSelectedFileIndex:selectedFileIndex + 1];
    }
}

-(IBAction)selectPreviousTab:(id)sender {
    if(mediaList && [tabs indexOfTabViewItem:tabs.selectedTabViewItem] != kCompareTabIndex && [mediaList count] && selectedFileIndex > 0) {
        [comboController selectPrevious:nil];
        [self setSelectedFileIndex:selectedFileIndex - 1];
    }
}

-(IBAction)closeFile:(id)sender {
    if(mediaList && [mediaList count]) {

        if ([tabs indexOfTabViewItem:tabs.selectedTabViewItem] == kCompareTabIndex) {
            if(compareView.selectedIndex >= 0 && (compareView.selectedIndex) < [mediaList count])
                [self closeFileAtIndex:(compareView.selectedIndex)];

            return;
        }

        NSUInteger oldSelectedFileIndex = selectedFileIndex;
        NSUInteger oldComboControllerIndex = [comboController selectionIndex];
        NSUInteger newSelectedFileIndex = oldSelectedFileIndex;
        NSUInteger newComboControllerIndex = oldComboControllerIndex;

       if(selectedFileIndex > 0 && [mediaList count] > 1) {
           newSelectedFileIndex = oldSelectedFileIndex - 1;
           newComboControllerIndex = oldComboControllerIndex - 1;
        }

        NSMutableArray* array = [comboController content];
        [array removeObjectAtIndex:oldSelectedFileIndex];

        [comboController setContent:array];
        [mediaList closeAtIndex:oldSelectedFileIndex];

        [comboController setSelectionIndex:newComboControllerIndex];
        [self setSelectedFileIndex:newSelectedFileIndex];
    }
}

-(IBAction)closeAllFiles:(id)sender {
    if(mediaList && [mediaList count]) {
        while([mediaList count]) {
            [mediaList closeAtIndex:0];
        }
        [comboController setContent:nil];
        [self setSelectedFileIndex:0];
    }
}

- (IBAction)clickOnSubscribe:(id)sender {
    [[SubscribeWindowController controller] show];
}

-(IBAction)advancedMode:(id)sender {
    if([sender isKindOfClass: [NSMenuItem class]]) {
        NSMenuItem* item = sender;

        BOOL newState = !item.state;
        [item setState:newState];

        [oMediaInfoList setOptionStatic:@"Complete" withValue:(newState?@"1":@"")];

        if(mediaList && selectedFileIndex < [mediaList count]) {
            [self showFileAtIndex:selectedFileIndex];
        }
    }
}

-(IBAction)fullParse:(id)sender {
    if([sender isKindOfClass: [NSMenuItem class]]) {
        NSMenuItem* item = sender;

        BOOL newState = !item.state;
        [item setState:newState];

        [oMediaInfoList setOptionStatic:@"ParseSpeed" withValue:(newState?@"1":@"0.5")];

        if(mediaList && selectedFileIndex < [mediaList count]) {
            [self showFileAtIndex:selectedFileIndex];
        }
    }
}

- (IBAction)showConformanceInfo:(id)sender {
    NSString *URL = [mediaList getConformanceURLForIndex:selectedFileIndex];
    [[NSWorkspace sharedWorkspace] openURL:[NSURL URLWithString:URL]];
}

@end
