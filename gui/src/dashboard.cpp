#include "dashboard.h"

#include <QGridLayout>
#include <QGroupBox>
#include <QLabel>
#include <QVBoxLayout>
#include <QFont>

Dashboard::Dashboard(QWidget *parent)
    : QWidget(parent)
{
    auto *layout = new QVBoxLayout(this);
    auto *grid = new QGridLayout();

    auto createPanel = [](const QString &title,
                          const QString &description) {
        auto *panel = new QGroupBox(title);
        auto *panelLayout = new QVBoxLayout(panel);

        auto *value = new QLabel(description);
        value->setWordWrap(true);

        panelLayout->addWidget(value);
        return panel;
    };

    auto *cpu = createPanel("Processor", "Awaiting CPU detection");
    auto *gpu = createPanel("Graphics", "Awaiting GPU detection");
    auto *ram = createPanel("Memory", "Awaiting RAM detection");
    auto *board = createPanel("Motherboard", "Awaiting motherboard detection");
    auto *storage = createPanel("Storage", "Awaiting drive detection");
    auto *network = createPanel("Network", "Awaiting network detection");

    grid->addWidget(cpu, 0, 0);
    grid->addWidget(gpu, 0, 1);
    grid->addWidget(ram, 1, 0);
    grid->addWidget(board, 1, 1);
    grid->addWidget(storage, 2, 0);
    grid->addWidget(network, 2, 1);

    auto *heading = new QLabel("System Overview");
    QFont headingFont = heading->font();
    headingFont.setPointSize(16);
    headingFont.setBold(true);
    heading->setFont(headingFont);

    layout->addWidget(heading);
    layout->addLayout(grid);
    layout->addStretch();
}
