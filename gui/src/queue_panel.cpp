#include "queue_panel.h"

#include <QVBoxLayout>
#include <QHBoxLayout>
#include <QListWidget>
#include <QPushButton>
#include <QLabel>

QueuePanel::QueuePanel(QWidget *parent)
    : QWidget(parent)
{
    auto *layout = new QVBoxLayout(this);

    auto *heading = new QLabel("Benchmark Queue");
    layout->addWidget(heading);

    jobList = new QListWidget();
    jobList->setSelectionMode(
        QAbstractItemView::SingleSelection
    );

    layout->addWidget(jobList);

    auto *buttons = new QHBoxLayout();

    addButton = new QPushButton("Add Job");
    removeButton = new QPushButton("Remove Selected");
    clearButton = new QPushButton("Clear Queue");

    buttons->addWidget(addButton);
    buttons->addWidget(removeButton);
    buttons->addWidget(clearButton);

    layout->addLayout(buttons);

    connect(
        addButton,
        &QPushButton::clicked,
        this,
        [this]() {
            addJob("New Benchmark Job");
        }
    );

    connect(
        removeButton,
        &QPushButton::clicked,
        this,
        &QueuePanel::removeSelectedJob
    );

    connect(
        clearButton,
        &QPushButton::clicked,
        this,
        &QueuePanel::clearQueue
    );
}

void QueuePanel::addJob(const QString &name)
{
    if (name.trimmed().isEmpty())
        return;

    jobList->addItem(name);
}

void QueuePanel::removeSelectedJob()
{
    delete jobList->takeItem(
        jobList->currentRow()
    );
}

void QueuePanel::clearQueue()
{
    jobList->clear();
}
