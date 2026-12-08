#pragma once

#include <QWidget>

class QLabel;

class HardwarePanel : public QWidget {
    Q_OBJECT

public:
    explicit HardwarePanel(QWidget *parent = nullptr);

    void setHardwareInfo(
        const QString &component,
        const QString &information
    );

private:
    QLabel *cpuInfo;
    QLabel *gpuInfo;
    QLabel *ramInfo;
    QLabel *motherboardInfo;
    QLabel *nvmeInfo;
    QLabel *sataInfo;
    QLabel *networkInfo;
};
