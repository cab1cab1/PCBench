#pragma once

#include <QWidget>
#include <QString>

class QListWidget;
class QPushButton;

class QueuePanel : public QWidget {
    Q_OBJECT

public:
    explicit QueuePanel(QWidget *parent = nullptr);

    void addJob(const QString &name);
    void removeSelectedJob();
    void clearQueue();

private:
    QListWidget *jobList;
    QPushButton *addButton;
    QPushButton *removeButton;
    QPushButton *clearButton;
};
