#pragma once

#include <QWidget>

class QListWidget;
class QPushButton;
class QLabel;

class BenchmarkPanel : public QWidget {
    Q_OBJECT

public:
    explicit BenchmarkPanel(QWidget *parent = nullptr);

signals:
    void startRequested();
    void stopRequested();

private:
    QListWidget *categories;
    QPushButton *startButton;
    QPushButton *stopButton;
};
