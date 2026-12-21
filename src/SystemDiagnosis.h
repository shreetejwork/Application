#ifndef SYSTEMDIAGNOSIS_H
#define SYSTEMDIAGNOSIS_H

#include <QObject>
#include <QString>

class SystemDiagnosis : public QObject
{
    Q_OBJECT

    Q_PROPERTY(int displayBrightness READ displayBrightness NOTIFY displayBrightnessChanged)
    Q_PROPERTY(bool displayBrightnessAvailable READ displayBrightnessAvailable NOTIFY displayBrightnessChanged)
    Q_PROPERTY(QString displayBrightnessStatus READ displayBrightnessStatus NOTIFY displayBrightnessChanged)

    Q_PROPERTY(QString ramUsage        READ ramUsage        NOTIFY dataChanged)
    Q_PROPERTY(QString memoryUsage     READ memoryUsage     NOTIFY dataChanged)
    Q_PROPERTY(QString temperature     READ temperature     NOTIFY dataChanged)
    Q_PROPERTY(QString inputVoltage    READ inputVoltage    NOTIFY dataChanged)

    Q_PROPERTY(double  ramUsed         READ ramUsed         NOTIFY dataChanged)
    Q_PROPERTY(double  ramTotal        READ ramTotal        NOTIFY dataChanged)
    Q_PROPERTY(double  memUsed         READ memUsed         NOTIFY dataChanged)
    Q_PROPERTY(double  memTotal        READ memTotal        NOTIFY dataChanged)
    Q_PROPERTY(double  temperatureValue READ temperatureValue NOTIFY dataChanged)
    Q_PROPERTY(double  inputVoltageValue READ inputVoltageValue NOTIFY dataChanged)
    Q_PROPERTY(bool    undervoltageDetected READ undervoltageDetected NOTIFY dataChanged)
    Q_PROPERTY(bool    undervoltageOccurred READ undervoltageOccurred NOTIFY dataChanged)
    Q_PROPERTY(bool    voltageStatusAvailable READ voltageStatusAvailable NOTIFY dataChanged)

public:
    explicit SystemDiagnosis(QObject *parent = nullptr);

    QString ramUsage()        const;
    QString memoryUsage()     const;
    QString temperature()     const;
    QString inputVoltage()    const;

    double  ramUsed()         const;
    double  ramTotal()        const;
    double  memUsed()         const;
    double  memTotal()        const;
    double  temperatureValue() const;
    double  inputVoltageValue() const;
    bool    undervoltageDetected() const;
    bool    undervoltageOccurred() const;
    bool    voltageStatusAvailable() const;
    int     displayBrightness() const;
    bool    displayBrightnessAvailable() const;
    QString displayBrightnessStatus() const;

    Q_INVOKABLE void update();
    Q_INVOKABLE bool refreshDisplayBrightness();
    Q_INVOKABLE bool setDisplayBrightness(int percent);

signals:
    void dataChanged();
    void displayBrightnessChanged();

private:
    enum class BrightnessBackend
    {
        None,
        Sysfs,
        DdcUtil,
        Xrandr
    };

    QString m_ram;
    QString m_mem;
    QString m_temp;
    QString m_inputVoltage;

    double  m_ramUsed   = 0.0;
    double  m_ramTotal  = 0.0;

    double  m_memUsed   = 0.0;
    double  m_memTotal  = 0.0;

    double  m_tempValue = 0.0;
    double  m_inputVoltageValue = -1.0;
    bool    m_undervoltageDetected = false;
    bool    m_undervoltageOccurred = false;
    bool    m_voltageStatusAvailable = false;
    int     m_displayBrightness = 0;
    int     m_maxDisplayBrightness = 0;
    bool    m_displayBrightnessAvailable = false;
    QString m_displayBrightnessStatus;
    QString m_displayBrightnessFilePath;
    QString m_xrandrOutputName;
    QString m_ddcutilPath;
    QString m_xrandrPath;
    BrightnessBackend m_brightnessBackend = BrightnessBackend::None;
    int m_ddcDisplayNumber = 0;
};

#endif
