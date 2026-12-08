#include "settings_panel.h"

#include <QVBoxLayout>
#include <QFormLayout>
#include <QGroupBox>
#include <QComboBox>
#include <QCheckBox>
#include <QSpinBox>
#include <QLabel>

SettingsPanel::SettingsPanel(QWidget *parent)
    : QWidget(parent)
{
    auto *layout = new QVBoxLayout(this);

    auto *generalGroup = new QGroupBox("General");
    auto *generalForm = new QFormLayout(generalGroup);

    themeSelector = new QComboBox();
    themeSelector->addItems({
        "System Default",
        "Light",
        "Dark"
    });

    languageSelector = new QComboBox();
    languageSelector->addItems({
        "English"
    });

    generalForm->addRow("Theme:", themeSelector);
    generalForm->addRow("Language:", languageSelector);

    layout->addWidget(generalGroup);

    auto *benchmarkGroup = new QGroupBox("Benchmarking");
    auto *benchmarkForm = new QFormLayout(benchmarkGroup);

    refreshInterval = new QSpinBox();
    refreshInterval->setRange(1, 60);
    refreshInterval->setValue(5);
    refreshInterval->setSuffix(" seconds");

    autoDetect = new QCheckBox(
        "Automatically detect hardware"
    );
    autoDetect->setChecked(true);

    benchmarkForm->addRow(
        "Hardware refresh interval:",
        refreshInterval
    );

    benchmarkForm->addRow(autoDetect);

    layout->addWidget(benchmarkGroup);

    auto *resultsGroup = new QGroupBox("Results");
    auto *resultsLayout = new QVBoxLayout(resultsGroup);

    saveResults = new QCheckBox(
        "Automatically save benchmark results"
    );
    saveResults->setChecked(true);

    resultsLayout->addWidget(saveResults);
    layout->addWidget(resultsGroup);

    layout->addStretch();
}
