/*  Copyright (c) MediaArea.net SARL. All Rights Reserved.
 *
 *  Use of this source code is governed by a BSD-style license that can
 *  be found in the License.html file in the root of the source tree.
 */

#include "export.h"
#include "ui_export.h"
#include <QFileDialog>
#include <QMessageBox>
#include "configtreetext.h"

Export::Export(const QString& filename, int mode, QWidget *parent) :
    QDialog(parent),
    ui(new Ui::Export),
    path(filename)
{
    ui->setupUi(this);

#if defined(_WIN32) && defined(WINAPI_FAMILY) && (WINAPI_FAMILY==WINAPI_FAMILY_APP) // Workaround render bug
    QString style = "QComboBox QAbstractItemView { border: 1px solid gray }";
    ui->comboBoxConfig->setStyleSheet(style);
    ui->comboBoxMode->setStyleSheet(style);
#else
    setWindowTitle(tr("Export"));
#endif

    QList<int> modes;
    modes << TEXT << HTML;
    for(int i=OUTPUTFORMAT;i<modeCount();i++)
        modes << i;
    modes << CSV << GRAPH;
    foreach(int i, modes) {
        ui->comboBoxMode->addItem(name(i),i);
        if(i==mode)
            ui->comboBoxMode->setCurrentIndex(ui->comboBoxMode->count()-1);
    }
    ConfigTreeText::fillComboBox(ui->comboBoxConfig);
}

Export::~Export()
{
    delete ui;
}

void Export::changeEvent(QEvent *e)
{
    QDialog::changeEvent(e);
    switch (e->type()) {
    case QEvent::LanguageChange:
        ui->retranslateUi(this);
        break;
    default:
        break;
    }
}

int Export::getExportMode() {
    return ui->comboBoxMode->itemData(ui->comboBoxMode->currentIndex()).toInt();
}

int Export::getExportConfig() {
    if(ui->comboBoxConfig->isEnabled())
        return ui->comboBoxConfig->itemData(ui->comboBoxConfig->currentIndex()).toInt();
    else
        return 0;
}

QString Export::getFileName() {
    return path;
}

QIODevice::OpenMode Export::getOpenMode() {
    if(ui->appendToFile->isChecked())
        return QIODevice::Append;
    else
        return QIODevice::WriteOnly;
}

Export::CSV_Options Export::getCSVOptions() {
    CSV_Options CSV{};
    CSV.Stream_Video = ui->CSV_Stream_Video->value();
    CSV.Stream_Audio = ui->CSV_Stream_Audio->value();
    CSV.Stream_Text = ui->CSV_Stream_Text->value();
    CSV.Stream_Other = ui->CSV_Stream_Other->value();
    CSV.Quote = ui->CSV_Quote->currentText();
    CSV.Separator_Col = ui->CSV_Separator_Col->currentText();
    CSV.Separator_Line = ui->CSV_Separator_Line->currentText();
    return CSV;
}

bool Export::isAdvancedChecked() {
    return ui->checkBoxAdvanced->isChecked();
}

int Export::modeCount() {
    return OUTPUTFORMAT+viewCount()-VIEW_OUTPUTFORMAT;
}

bool Export::isOutputFormat(int mode) {
    return mode>=OUTPUTFORMAT && mode<modeCount();
}

const Core::output_format& Export::outputFormat(int mode) {
    return ::outputFormat(VIEW_OUTPUTFORMAT+mode-OUTPUTFORMAT);
}

QString Export::keyMode(int mode) {
    if(isOutputFormat(mode))
        return keyView(VIEW_OUTPUTFORMAT+mode-OUTPUTFORMAT);
    switch(mode) {
    case TEXT: return "Text";
    case HTML: return "HTML";
    case CSV: return "CSV";
    case GRAPH: return "Graph";
    default: return QString();
    }
}

int Export::modeFromSetting(const QVariant& value) {
    bool isIndex;
    int index=value.toInt(&isIndex);
    QString key;
    if(isIndex) {
        // Indexes of the modes in older versions
        static const char* const oldModes[]={
            "Text", "HTML", "XML", "JSON", "CSV", "Graph", "PBCore_1.2", "PBCore_2.0",
            "EBUCore_1.5", "EBUCore_1.6", "EBUCore_1.8_ps", "EBUCore_1.8_sp", "EBUCore_1.8_ps_JSON", "EBUCore_1.8_sp_JSON",
            "FIMS_1.1", "FIMS_1.2", "FIMS_1.3", "MPEG-7_Strict", "MPEG-7_Relaxed", "MPEG-7_Extended", "NISO_Z39.87",
        };
        if(index<0 || index>=(int)(sizeof(oldModes)/sizeof(oldModes[0])))
            return TEXT;
        key=oldModes[index];
    }
    else
        key=value.toString();
    for(int mode=0;mode<modeCount();mode++)
        if(key.compare(keyMode(mode), Qt::CaseInsensitive)==0)
            return mode;
    return TEXT;
}

QString Export::extension(int mode) {
    if(isOutputFormat(mode))
        return QString::fromWCharArray(outputFormat(mode).Extension().c_str());
    switch(mode) {
    default:
    case TEXT: return "txt";
        break;
    case HTML: return "html";
        break;
    case CSV: return "csv";
        break;
    case GRAPH: return "svg";
        break;
    }
}

QString Export::extensionName(int mode) {
    if(isOutputFormat(mode)) {
        const Core::output_format& f=outputFormat(mode);
        if(f.MimeType==__T("application/ld+json"))
            return "JSON-LD";
        if(f.IsJson())
            return "JSON";
        if(f.IsXml())
            return "XML";
        return tr("Text");
    }
    switch(mode) {
    default:
    case TEXT: return tr("Text");
        break;
    case HTML: return "HTML";
        break;
    case CSV: return "CSV";
        break;
    case GRAPH: return tr("Graph");
        break;
    }
}

QString Export::name(int mode) {
    if(isOutputFormat(mode))
        return nameView(VIEW_OUTPUTFORMAT+mode-OUTPUTFORMAT);
    switch(mode) {
    default:
    case TEXT: return tr("Text");
        break;
    case HTML: return tr("HTML");
        break;
    case CSV: return tr("CSV");
        break;
    case GRAPH: return tr("Graph");
        break;
    }
}

void Export::on_comboBoxMode_currentIndexChanged(int index)
{
    int mode=ui->comboBoxMode->itemData(index).toInt();
    QStringList filename = path.split(".");
    filename[filename.size()-1] = extension(mode);
    path = filename.join(".");

    if(isOutputFormat(mode)) {
        ui->comboBoxConfig->setEnabled(false);
        ui->checkBoxAdvanced->setEnabled(false);
    }
    else switch(mode) {
    default:
    case TEXT:
        ui->comboBoxConfig->setDisabled(ui->checkBoxAdvanced->isChecked());
        ui->checkBoxAdvanced->setEnabled(true);
        break;
    case GRAPH:
        ui->comboBoxConfig->setEnabled(false);
        ui->checkBoxAdvanced->setEnabled(false);
        break;
    case CSV:
    case HTML:
        ui->comboBoxConfig->setEnabled(false);
        ui->checkBoxAdvanced->setEnabled(true);
        break;
    }

    auto CSV_Options_Visibility{ false };
    if (mode == CSV)
        CSV_Options_Visibility = true;

    ui->label_3->setVisible(CSV_Options_Visibility);
    ui->label_4->setVisible(CSV_Options_Visibility);
    ui->label_5->setVisible(CSV_Options_Visibility);
    ui->label_6->setVisible(CSV_Options_Visibility);
    ui->label_7->setVisible(CSV_Options_Visibility);
    ui->label_8->setVisible(CSV_Options_Visibility);
    ui->label_9->setVisible(CSV_Options_Visibility);
    ui->CSV_Quote->setVisible(CSV_Options_Visibility);
    ui->CSV_Separator_Col->setVisible(CSV_Options_Visibility);
    ui->CSV_Separator_Line->setVisible(CSV_Options_Visibility);
    ui->CSV_Stream_Audio->setVisible(CSV_Options_Visibility);
    ui->CSV_Stream_Other->setVisible(CSV_Options_Visibility);
    ui->CSV_Stream_Text->setVisible(CSV_Options_Visibility);
    ui->CSV_Stream_Video->setVisible(CSV_Options_Visibility);
}

void Export::on_checkBoxAdvanced_toggled(bool checked)
{
    ui->comboBoxConfig->setEnabled( (!checked) && (ui->comboBoxMode->itemData(ui->comboBoxMode->currentIndex()).toInt()==TEXT) );
}

void Export::on_buttonBox_accepted()
{
    path = QFileDialog::getSaveFileName(this,tr("Save File"),QDir(path).absolutePath(), QString(tr("%1 files (*.%2)")).arg(extensionName(getExportMode()), extension(getExportMode())));
}
