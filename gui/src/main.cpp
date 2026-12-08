#include "dashboard.h"
#include "benchmark_panel.h"
#include "hardware_panel.h"
#include "results_panel.h"
#include "queue_panel.h"
#include "settings_panel.h"

#include <QApplication>
#include <QMainWindow>
#include <QWidget>
#include <QVBoxLayout>
#include <QMenuBar>
#include <QToolBar>
#include <QStatusBar>
#include <QTabWidget>
#include <QLabel>
#include <QTextEdit>
#include <QProgressBar>
#include <QAction>
#include <QFont>
#include <QDockWidget>
#include <QMenu>

class PCBenchWindow : public QMainWindow {
public:
    PCBenchWindow(QWidget *parent = nullptr)
        : QMainWindow(parent)
    {
        setWindowTitle("PCBench");
        resize(1200, 800);
        setMinimumSize(900, 600);

        createMenus();
        createToolbar();
        createWorkspace();
        createActivityPanel();

        statusBar()->showMessage("PCBench ready");
    }

private:
    QTabWidget *tabs;
    QTextEdit *activityLog;
    QProgressBar *progressBar;
    QDockWidget *dockActivity;

    void createMenus() {
        QMenu *fileMenu = menuBar()->addMenu("&File");
        QMenu *benchmarkMenu = menuBar()->addMenu("&Benchmark");
        QMenu *viewMenu = menuBar()->addMenu("&View");
        QMenu *helpMenu = menuBar()->addMenu("&Help");

        fileMenu->addAction("Export Results");
        fileMenu->addSeparator();
        fileMenu->addAction("Exit", this, &QWidget::close);

        benchmarkMenu->addAction("Start Benchmark");
        benchmarkMenu->addAction("Stop Benchmark");

        viewMenu->addAction("System Overview");
        viewMenu->addAction("Activity Log");

        helpMenu->addAction("About PCBench");
    }

    void createToolbar() {
        QToolBar *toolbar = addToolBar("Main Toolbar");
        toolbar->setMovable(false);

        toolbar->addAction("System");
        toolbar->addAction("Profiles");
        toolbar->addAction("Results");
        toolbar->addSeparator();
        toolbar->addAction("Settings");
    }

    void createWorkspace() {
        QWidget *central = new QWidget(this);
        QVBoxLayout *layout = new QVBoxLayout(central);

        QLabel *heading = new QLabel(
            "PC Hardware Benchmarking"
        );

        QFont headingFont = heading->font();
        headingFont.setPointSize(18);
        headingFont.setBold(true);
        heading->setFont(headingFont);

        tabs = new QTabWidget();

        tabs->addTab(new Dashboard(), "Overview");
        tabs->addTab(new HardwarePanel(), "Hardware");
        tabs->addTab(new BenchmarkPanel(), "Benchmarks");
        tabs->addTab(new ResultsPanel(), "Results");
        tabs->addTab(new QueuePanel(), "Queue");
        tabs->addTab(new SettingsPanel(), "Settings");

        layout->addWidget(heading);
        layout->addWidget(tabs);

        setCentralWidget(central);
    }

    void createActivityPanel() {
        QWidget *panel = new QWidget();
        QVBoxLayout *layout = new QVBoxLayout(panel);

        QLabel *title = new QLabel("Activity Log");

        activityLog = new QTextEdit();
        activityLog->setReadOnly(true);
        activityLog->setMaximumHeight(110);
        activityLog->append("PCBench initialized.");

        progressBar = new QProgressBar();
        progressBar->setValue(0);

        layout->addWidget(title);
        layout->addWidget(activityLog);
        layout->addWidget(progressBar);

        dockActivity = new QDockWidget("Activity", this);
        dockActivity->setWidget(panel);

        addDockWidget(
            Qt::BottomDockWidgetArea,
            dockActivity
        );
    }
};

int main(int argc, char *argv[]) {
    QApplication app(argc, argv);

    QApplication::setApplicationName("PCBench");
    QApplication::setOrganizationName("PCBench");

    PCBenchWindow window;
    window.show();

    return app.exec();
}
