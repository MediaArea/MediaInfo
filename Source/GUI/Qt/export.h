/*  Copyright (c) MediaArea.net SARL. All Rights Reserved.
 *
 *  Use of this source code is governed by a BSD-style license that can
 *  be found in the License.html file in the root of the source tree.
 */

#ifndef EXPORT_H
#define EXPORT_H

#include <QDialog>
#include <QIODevice>
#include <QDebug>
#include <QVariant>
#include "views.h"

namespace Ui {
    class Export;
}

class Export : public QDialog {
    Q_OBJECT
public:
    // Modes of the GUI, then the output formats provided by MediaInfoLib (see views.h)
    enum ExportMode {
        TEXT=0,
        HTML=1,
        CSV,
        GRAPH,
        OUTPUTFORMAT, // First output format provided by MediaInfoLib
    };
    static int modeCount();
    static bool isOutputFormat(int mode);
    static QString keyMode(int mode); // Name in the settings
    static int modeFromSetting(const QVariant& value); // Also reads the mode indexes of older versions
    static const Core::output_format& outputFormat(int mode);

    Export(const QString& filename, int mode, QWidget *parent = 0);
    ~Export();
    int getExportMode();
    int getExportConfig();
    QString getFileName();
    QIODevice::OpenMode getOpenMode();
    bool isAdvancedChecked();
    QString extension(int mode);
    QString extensionName(int mode);
    QString name(int mode);

    struct CSV_Options {
        int Stream_Video{};
        int Stream_Audio{};
        int Stream_Text{};
        int Stream_Other{};
        QString Quote;
        QString Separator_Col;
        QString Separator_Line;
    };
    CSV_Options getCSVOptions();

protected:
    void changeEvent(QEvent *e);

private:
    Ui::Export *ui;
    QString path;

private slots:
    void on_checkBoxAdvanced_toggled(bool checked);
    void on_comboBoxMode_currentIndexChanged(int index);
    void on_buttonBox_accepted();
};

#endif // EXPORT_H
