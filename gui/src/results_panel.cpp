#include "results_panel.h"

#include <QVBoxLayout>
#include <QHBoxLayout>
#include <QTableWidget>
#include <QHeaderView>
#include <QLabel>
#include <QPushButton>
#include <QGroupBox>

ResultsPanel::ResultsPanel(QWidget *parent)
    : QWidget(parent)
{
    auto *layout = new QVBoxLayout(this);

    auto *summary = new QGroupBox("Benchmark Summary");
    auto *summaryLayout = new QVBoxLayout(summary);

    summaryLabel = new QLabel(
        "No benchmark results available."
    );

    summaryLayout->addWidget(summaryLabel);
    layout->addWidget(summary);

    resultsTable = new QTableWidget(0, 4);
    resultsTable->setHorizontalHeaderLabels({
        "Benchmark",
        "Component",
        "Score",
        "Status"
    });

    resultsTable->horizontalHeader()->setSectionResizeMode(
        QHeaderView::Stretch
    );

    resultsTable->setEditTriggers(
        QAbstractItemView::NoEditTriggers
    );

    resultsTable->setSelectionBehavior(
        QAbstractItemView::SelectRows
    );

    layout->addWidget(resultsTable);

    auto *buttonLayout = new QHBoxLayout();

    clearButton = new QPushButton("Clear Results");

    buttonLayout->addStretch();
    buttonLayout->addWidget(clearButton);

    layout->addLayout(buttonLayout);

    connect(
        clearButton,
        &QPushButton::clicked,
        this,
        &ResultsPanel::clearResults
    );
}

void ResultsPanel::addResult(
    const QString &benchmark,
    const QString &component,
    const QString &score,
    const QString &status
)
{
    int row = resultsTable->rowCount();
    resultsTable->insertRow(row);

    resultsTable->setItem(
        row, 0, new QTableWidgetItem(benchmark)
    );

    resultsTable->setItem(
        row, 1, new QTableWidgetItem(component)
    );

    resultsTable->setItem(
        row, 2, new QTableWidgetItem(score)
    );

    resultsTable->setItem(
        row, 3, new QTableWidgetItem(status)
    );

    summaryLabel->setText(
        QString("Total benchmark results: %1")
            .arg(resultsTable->rowCount())
    );
}

void ResultsPanel::clearResults()
{
    resultsTable->setRowCount(0);
    summaryLabel->setText(
        "No benchmark results available."
    );
}
