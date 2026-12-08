#include "hardware_panel.h"

#include <QGridLayout>
#include <QGroupBox>
#include <QLabel>
#include <QVBoxLayout>

HardwarePanel::HardwarePanel(QWidget *parent)
    : QWidget(parent)
{
    auto *layout = new QVBoxLayout(this);
    auto *grid = new QGridLayout();

    auto createPanel = [](const QString &title, QLabel **info) {
        auto *group = new QGroupBox(title);
        auto *panelLayout = new QVBoxLayout(group);

        *info = new QLabel("Awaiting detection...");
        (*info)->setWordWrap(true);

        panelLayout->addWidget(*info);
        return group;
    };

    grid->addWidget(createPanel("Processor", &cpuInfo), 0, 0);
    grid->addWidget(createPanel("Graphics", &gpuInfo), 0, 1);
    grid->addWidget(createPanel("Memory", &ramInfo), 1, 0);
    grid->addWidget(createPanel("Motherboard", &motherboardInfo), 1, 1);
    grid->addWidget(createPanel("NVMe Storage", &nvmeInfo), 2, 0);
    grid->addWidget(createPanel("SATA Storage", &sataInfo), 2, 1);
    grid->addWidget(createPanel("Network", &networkInfo), 3, 0, 1, 2);

    layout->addLayout(grid);
    layout->addStretch();
}

void HardwarePanel::setHardwareInfo(
    const QString &component,
    const QString &information
) {
    if (component == "CPU")
        cpuInfo->setText(information);
    else if (component == "GPU")
        gpuInfo->setText(information);
    else if (component == "RAM")
        ramInfo->setText(information);
    else if (component == "Motherboard")
        motherboardInfo->setText(information);
    else if (component == "NVMe")
        nvmeInfo->setText(information);
    else if (component == "SATA")
        sataInfo->setText(information);
    else if (component == "Network")
        networkInfo->setText(information);
}
