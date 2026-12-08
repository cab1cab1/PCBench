#pragma once

#include <QWidget>
#include <QString>

class QTableWidget;
class QLabel;
class QPushButton;

class ResultsPanel : public QWidget {
    Q_OBJECT

public:
    explicit ResultsPanel(QWidget *parent = nullptr);

    void addResult(
        const QString &benchmark,
        const QString &component,
        const QString &score,
        const QString &status
    );

    void clearResults();

private:
    QTableWidget *resultsTable;
    QLabel *summaryLabel;
    QPushButton *clearButton;
};
