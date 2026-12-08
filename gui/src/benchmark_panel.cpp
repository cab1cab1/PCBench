#include "benchmark_panel.h"

#include <QVBoxLayout>
#include <QHBoxLayout>
#include <QGroupBox>
#include <QListWidget>
#include <QPushButton>
#include <QLabel>

BenchmarkPanel::BenchmarkPanel(QWidget *parent)
    : QWidget(parent)
{
    auto *layout = new QVBoxLayout(this);

    auto *title = new QLabel("Benchmark Configuration");
    auto *group = new QGroupBox("Hardware Categories");

    auto *groupLayout = new QVBoxLayout(group);

    categories = new QListWidget();
    categories->addItems({
        "CPU",
        "GPU",
        "RAM",
        "Motherboard",
        "NVMe Storage",
        "SATA Storage",
        "Network"
    });

    categories->setSelectionMode(
        QAbstractItemView::MultiSelection
    );

    groupLayout->addWidget(categories);

    startButton = new QPushButton("Start Benchmark");
    stopButton = new QPushButton("Stop Benchmark");

    stopButton->setEnabled(false);

    auto *buttonLayout = new QHBoxLayout();
    buttonLayout->addWidget(startButton);
    buttonLayout->addWidget(stopButton);

    layout->addWidget(title);
    layout->addWidget(group);
    layout->addLayout(buttonLayout);
    layout->addStretch();

    connect(startButton, &QPushButton::clicked,
            this, &BenchmarkPanel::startRequested);

    connect(stopButton, &QPushButton::clicked,
            this, &BenchmarkPanel::stopRequested);

    connect(startButton, &QPushButton::clicked,
            this, [this]() {
                startButton->setEnabled(false);
                stopButton->setEnabled(true);
            });

    connect(stopButton, &QPushButton::clicked,
            this, [this]() {
                startButton->setEnabled(true);
                stopButton->setEnabled(false);
            });
}
