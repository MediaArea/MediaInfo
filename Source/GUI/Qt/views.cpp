/*  Copyright (c) MediaArea.net SARL. All Rights Reserved.
 *
 *  Use of this source code is governed by a BSD-style license that can
 *  be found in the License.html file in the root of the source tree.
 */

#include "views.h"
#include <QObject>
#include <vector>
#include <ZenLib/Ztring.h>
using namespace ZenLib;
#define wstring2QString(_DATA) \
    QString::fromUtf8(Ztring(_DATA).To_UTF8().c_str())

// Output formats provided by MediaInfoLib, except the ones with a dedicated view
static const std::vector<const Core::output_format*>& outputFormats() {
    static std::vector<const Core::output_format*> list;
    if(list.empty()) {
        for(const Core::output_format& f : Core::OutputFormats_Get()) {
            if(f.Name!=__T("Text") && f.Name!=__T("HTML"))
                list.push_back(&f);
        }
    }
    return list;
}

int viewCount() {
    return VIEW_OUTPUTFORMAT+(int)outputFormats().size();
}

QList<ViewMode> viewMenuOrder() {
    QList<ViewMode> list;
    list << VIEW_EASY << VIEW_SHEET << VIEW_TREE << VIEW_TEXT << VIEW_HTML;
    for(int v=VIEW_OUTPUTFORMAT;v<viewCount();v++)
        list << v;
    list << VIEW_CSV << VIEW_GRAPH << VIEW_CUSTOM;
    return list;
}

bool isOutputFormatView(ViewMode v) {
    return v>=VIEW_OUTPUTFORMAT && v<viewCount();
}

const Core::output_format& outputFormat(ViewMode v) {
    return *outputFormats()[v-VIEW_OUTPUTFORMAT];
}

QString nameView(ViewMode v) {
   if(isOutputFormatView(v))
       return wstring2QString(outputFormat(v).Description);
   switch(v) {
   case VIEW_EASY: return QObject::tr("Easy");
       break;
   case VIEW_SHEET: return QObject::tr("Sheet");
       break;
   case VIEW_TREE: return QObject::tr("Tree");
       break;
   case VIEW_TEXT: return QObject::tr("Text");
       break;
   case VIEW_HTML: return QObject::tr("HTML");
       break;
   case VIEW_CSV: return QObject::tr("CSV");
       break;
   case VIEW_GRAPH: return QObject::tr("Graph");
       break;
   case VIEW_CUSTOM: return QObject::tr("Custom");
       break;
   default: return QObject::tr("Unknown view");
       break;
   }
}

QString keyView(ViewMode v) {
   if(isOutputFormatView(v))
       return wstring2QString(outputFormat(v).Name);
   switch(v) {
   case VIEW_EASY: return "Easy";
   case VIEW_SHEET: return "Sheet";
   case VIEW_TREE: return "Tree";
   case VIEW_TEXT: return "Text";
   case VIEW_HTML: return "HTML";
   case VIEW_CSV: return "CSV";
   case VIEW_GRAPH: return "Graph";
   case VIEW_CUSTOM: return "Custom";
   default: return QString();
   }
}

ViewMode viewFromKey(const QString& key) {
    for(int v=0;v<viewCount();v++)
        if(key.compare(keyView(v), Qt::CaseInsensitive)==0)
            return v;
    return -1;
}

ViewMode viewFromSetting(const QVariant& value) {
    bool isIndex;
    int index=value.toInt(&isIndex);
    if(!isIndex) {
        ViewMode v=viewFromKey(value.toString());
        return v>=0?v:VIEW_EASY;
    }

    // Indexes of the views in older versions
    static const char* const oldViews[]={
        "Easy", "Sheet", "Tree", "Text", "HTML", "XML", "JSON", "CSV", "Graph",
        "PBCore_1.2", "PBCore_2.0", "MPEG-7_Strict", "MPEG-7_Relaxed", "MPEG-7_Extended",
        "EBUCore_1.5", "EBUCore_1.6", "EBUCore_1.8_ps", "EBUCore_1.8_sp", "EBUCore_1.8_ps_JSON", "EBUCore_1.8_sp_JSON",
        "FIMS_1.1", "FIMS_1.2", "FIMS_1.3", "NISO_Z39.87", "Custom",
    };
    if(index<0 || index>=(int)(sizeof(oldViews)/sizeof(oldViews[0])))
        return VIEW_EASY;
    ViewMode v=viewFromKey(oldViews[index]);
    return v>=0?v:VIEW_EASY;
}
