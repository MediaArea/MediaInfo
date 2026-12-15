/*  Copyright (c) MediaArea.net SARL. All Rights Reserved.
 *
 *  Use of this source code is governed by a BSD-style license that can
 *  be found in the License.html file in the root of the source tree.
 */

#ifndef VIEWS_H
#define VIEWS_H
#include <QtCore/QString>
#include <QtCore/QList>
#include <QtCore/QVariant>
#include <QtCore/QDebug>
#include "Common/Core.h"

// Views of the GUI, then the output formats provided by MediaInfoLib (Info_OutputFormats)
enum {
    VIEW_EASY=0,
    VIEW_SHEET,
    VIEW_TREE,
    VIEW_TEXT,
    VIEW_HTML,
    VIEW_CSV,
    VIEW_GRAPH,
    VIEW_CUSTOM,
    VIEW_OUTPUTFORMAT, // First output format provided by MediaInfoLib
};
typedef int ViewMode;

int viewCount();
QList<ViewMode> viewMenuOrder();
QString nameView(ViewMode v); // Label
QString keyView(ViewMode v); // Name in the settings and in the command line
ViewMode viewFromKey(const QString& key); // -1 if unknown
ViewMode viewFromSetting(const QVariant& value); // Also reads the view indexes of older versions
bool isOutputFormatView(ViewMode v);
const Core::output_format& outputFormat(ViewMode v);

#endif // VIEWS_H
