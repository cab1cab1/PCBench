#pragma once

#include <QWidget>

class QComboBox;
class QCheckBox;
class QSpinBox;

class SettingsPanel : public QWidget {
    Q_OBJECT

public:
    explicit SettingsPanel(QWidget *parent = nullptr);

private:
    QComboBox *themeSelector;
    QComboBox *languageSelector;
    QSpinBox *refreshInterval;
    QCheckBox *saveResults;
    QCheckBox *autoDetect;
};
