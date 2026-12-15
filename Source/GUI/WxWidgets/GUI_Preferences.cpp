/*  Copyright (c) MediaArea.net SARL. All Rights Reserved.
 *
 *  Use of this source code is governed by a BSD-style license that can
 *  be found in the License.html file in the root of the source tree.
 */

//---------------------------------------------------------------------------
#include "wx/wxprec.h"
#ifndef WX_PRECOMP
    #include "wx/wx.h"
#endif
#include "wx/config.h"
#ifdef __BORLANDC__
    #pragma hdrstop
#endif
#include "GUI/WxWidgets/GUI_Preferences.h"
#include "GUI/WxWidgets/GUI_Main.h"
#include "Common/Core.h"

//---------------------------------------------------------------------------

//***************************************************************************
// GUI_Preference_Panel_General
//***************************************************************************

//---------------------------------------------------------------------------
GUI_Preference_Panel_General::GUI_Preference_Panel_General(wxWindow* Parent, GUI_Main* Main) : wxPanel(Parent), Main(Main)
{
    // Init
    wxSizer* Sizer=new wxBoxSizer(wxVERTICAL);

    // Default view
    ViewsLabel=new wxStaticText(this, wxID_ANY, wxT("Default view:"));
    wxArrayString Views;
    Views.Add(wxT("Easy")); ViewsKeys.push_back(wxT("Easy"));
    Views.Add(wxT("Text")); ViewsKeys.push_back(wxT("Text"));
    Views.Add(wxT("HTML")); ViewsKeys.push_back(wxT("HTML"));
    const std::vector<Core::output_format>& OutputFormats=Core::OutputFormats_Get();
    for (size_t Pos=0; Pos<OutputFormats.size(); Pos++)
        if (Pos<Main->Menu_View_OutputFormats.size() && Main->Menu_View_OutputFormats[Pos])
        {
            Views.Add(OutputFormats[Pos].Description.c_str());
            ViewsKeys.push_back(OutputFormats[Pos].Name.c_str());
        }
    ViewsComboBox=new wxComboBox(this, wxID_ANY, wxT("Select an option"), wxDefaultPosition,
                                 wxDefaultSize, Views, wxCB_READONLY);
    ViewsComboBox->Bind(wxEVT_COMBOBOX, &GUI_Preference_Panel_General::ChangeDefaultView, this);

    // Font size
    SizesLabel=new wxStaticText(this, wxID_ANY, wxT("Font size for text views:"));
    wxString Sizes[]=
    {
        wxT("Extra small"),
        wxT("Very small"),
        wxT("Small"),
        wxT("Normal"),
        wxT("Large"),
        wxT("Very large"),
        wxT("Extra large")
    };
    SizesComboBox=new wxComboBox(this, wxID_ANY, wxT("Select an option"), wxDefaultPosition,
                                 wxDefaultSize, WXSIZEOF(Sizes), Sizes, wxCB_READONLY);
    SizesComboBox->Bind(wxEVT_COMBOBOX, &GUI_Preference_Panel_General::ChangeTextSize, this);

    Sizer->Add(ViewsLabel, 0, wxALL | wxALIGN_LEFT, 20);
    Sizer->Add(ViewsComboBox, 0, wxALL | wxEXPAND, 20);
    Sizer->Add(SizesLabel, 0, wxALL | wxALIGN_LEFT, 20);
    Sizer->Add(SizesComboBox, 0, wxALL | wxEXPAND, 20);
    SetSizerAndFit(Sizer);
}

//---------------------------------------------------------------------------
bool GUI_Preference_Panel_General::TransferDataToWindow()
{
    wxConfigBase* Config=wxConfigBase::Get();

    wxString View=Config->Read(wxT("/View"), wxT("Easy"));
    int OutputFormat_Pos=GUI_Main::OutputFormat_Find(View);
    if (OutputFormat_Pos>=0)
        View=Core::OutputFormats_Get()[OutputFormat_Pos].Name.c_str();
    ViewsComboBox->SetSelection(0);
    for (size_t Pos=0; Pos<ViewsKeys.size(); Pos++)
        if (ViewsKeys[Pos]==View)
            ViewsComboBox->SetSelection((int)Pos);

    long TextSize=Config->ReadLong(wxT("/TextSize"), 0);
    if (TextSize+3<SizesComboBox->GetCount())
        SizesComboBox->SetSelection(TextSize+3);
    else
        SizesComboBox->SetSelection(3);

    return true;
}

//---------------------------------------------------------------------------
bool GUI_Preference_Panel_General::TransferDataFromWindow()
{
    wxConfigBase* Config=wxConfigBase::Get();
    if (Config==NULL)
        return false;

    int Selection=ViewsComboBox->GetSelection();
    Config->Write(wxT("/View"), Selection>=0 && Selection<(int)ViewsKeys.size()?ViewsKeys[Selection]:wxString(wxT("Easy")));

    Config->Write(wxT("/TextSize"), SizesComboBox->GetSelection()-3);
    Main->View_Refresh();

    return true;
}

//---------------------------------------------------------------------------
void GUI_Preference_Panel_General::UpdateSettingsIfNecessary()
{
    if (wxPreferencesEditor::ShouldApplyChangesImmediately())
        TransferDataFromWindow();
}

//---------------------------------------------------------------------------
void GUI_Preference_Panel_General::ChangeDefaultView(wxCommandEvent&)
{
    UpdateSettingsIfNecessary();
}

//---------------------------------------------------------------------------
void GUI_Preference_Panel_General::ChangeTextSize(wxCommandEvent&)
{
    UpdateSettingsIfNecessary();
}

//***************************************************************************
// GUI_Preference_Panel_Advanced
//***************************************************************************

//---------------------------------------------------------------------------
GUI_Preference_Panel_Advanced::GUI_Preference_Panel_Advanced(wxWindow* Parent, GUI_Main* Main) : wxPanel(Parent), Main(Main)
{
    // Init
    wxSizer* Sizer=new wxBoxSizer(wxVERTICAL);

    // Captions display option
    DisplayCaptionsLabel=new wxStaticText(this, wxID_ANY, wxT("Handling of 608/708 streams:"));
    wxString DisplayCaptionsOptions[]=
    {
        wxT("When content is detected"),
        wxT("When content or a command is detected"),
        wxT("Even when no content or command is detected")
    };
    DisplayCaptionsComboBox=new wxComboBox(this, wxID_ANY, wxT("Select an option"), wxDefaultPosition,
                                 wxDefaultSize, WXSIZEOF(DisplayCaptionsOptions), DisplayCaptionsOptions, wxCB_READONLY);
    DisplayCaptionsComboBox->Bind(wxEVT_COMBOBOX, &GUI_Preference_Panel_Advanced::ChangeCaptionsDisplayOption, this);


    Sizer->Add(DisplayCaptionsLabel, 0, wxALL | wxALIGN_LEFT, 20);
    Sizer->Add(DisplayCaptionsComboBox, 0, wxALL | wxEXPAND, 20);
    SetSizerAndFit(Sizer);
}

//---------------------------------------------------------------------------
bool GUI_Preference_Panel_Advanced::TransferDataToWindow()
{
    wxConfigBase* Config=wxConfigBase::Get();

    wxString Option=Config->Read(wxT("/DisplayCaptions"), wxT("Command"));
    if (Option==wxT("Content"))
        DisplayCaptionsComboBox->SetSelection(0);
    else if (Option==wxT("Command"))
        DisplayCaptionsComboBox->SetSelection(1);
    else if (Option==wxT("Stream"))
        DisplayCaptionsComboBox->SetSelection(2);
    else
        DisplayCaptionsComboBox->SetSelection(1);

    return true;
}

//---------------------------------------------------------------------------
bool GUI_Preference_Panel_Advanced::TransferDataFromWindow()
{
    wxConfigBase* Config=wxConfigBase::Get();
    if (Config==NULL)
        return false;

    switch (DisplayCaptionsComboBox->GetSelection())
    {
        case 0: Config->Write(wxT("/DisplayCaptions"), wxT("Content")); break;
        case 1: Config->Write(wxT("/DisplayCaptions"), wxT("Command")); break;
        case 2: Config->Write(wxT("/DisplayCaptions"), wxT("Stream")); break;
        default: Config->Write(wxT("/DisplayCaptions"), wxT("Command")); break;
    }

    Main->View_Refresh();

    return true;
}

//---------------------------------------------------------------------------
void GUI_Preference_Panel_Advanced::UpdateSettingsIfNecessary()
{
    if (wxPreferencesEditor::ShouldApplyChangesImmediately())
        TransferDataFromWindow();
}

//---------------------------------------------------------------------------
void GUI_Preference_Panel_Advanced::ChangeCaptionsDisplayOption(wxCommandEvent&)
{
    UpdateSettingsIfNecessary();
}

//***************************************************************************
// GUI_Preferences_Page_General
//***************************************************************************

//---------------------------------------------------------------------------
GUI_Preferences_Page_General::GUI_Preferences_Page_General(GUI_Main* Main) : wxStockPreferencesPage(Kind_General), Main(Main)
{
}

//---------------------------------------------------------------------------
wxWindow* GUI_Preferences_Page_General::CreateWindow(wxWindow* Parent)
{
    return new GUI_Preference_Panel_General(Parent, Main);
}

//***************************************************************************
// GUI_Preferences_Page_Advanced
//***************************************************************************

//---------------------------------------------------------------------------
GUI_Preferences_Page_Advanced::GUI_Preferences_Page_Advanced(GUI_Main* Main) : wxStockPreferencesPage(Kind_Advanced), Main(Main)
{
}

//---------------------------------------------------------------------------
wxWindow* GUI_Preferences_Page_Advanced::CreateWindow(wxWindow* Parent)
{
    return new GUI_Preference_Panel_Advanced(Parent, Main);
}
