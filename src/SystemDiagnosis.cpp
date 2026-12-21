#include "SystemDiagnosis.h"
#include <QHash>
#include <QDir>
#include <QFile>
#include <QDebug>
#include <QProcess>
#include <QRegularExpression>
#include <QStandardPaths>

SystemDiagnosis::SystemDiagnosis(QObject *parent) : QObject(parent) {}

// ===== STRING GETTERS =====
QString SystemDiagnosis::ramUsage()    const { return m_ram;  }
QString SystemDiagnosis::memoryUsage() const { return m_mem;  }
QString SystemDiagnosis::temperature() const { return m_temp; }
QString SystemDiagnosis::inputVoltage() const { return m_inputVoltage; }

// ===== NUMERIC GETTERS =====
double SystemDiagnosis::ramUsed()          const { return m_ramUsed;   }
double SystemDiagnosis::ramTotal()         const { return m_ramTotal;  }
double SystemDiagnosis::memUsed()          const { return m_memUsed;   }
double SystemDiagnosis::memTotal()         const { return m_memTotal;  }
double SystemDiagnosis::temperatureValue() const { return m_tempValue; }
double SystemDiagnosis::inputVoltageValue() const { return m_inputVoltageValue; }
bool SystemDiagnosis::undervoltageDetected() const { return m_undervoltageDetected; }
bool SystemDiagnosis::undervoltageOccurred() const { return m_undervoltageOccurred; }
bool SystemDiagnosis::voltageStatusAvailable() const { return m_voltageStatusAvailable; }
int SystemDiagnosis::displayBrightness() const { return m_displayBrightness; }
bool SystemDiagnosis::displayBrightnessAvailable() const { return m_displayBrightnessAvailable; }
QString SystemDiagnosis::displayBrightnessStatus() const { return m_displayBrightnessStatus; }

static bool readIntegerFile(const QString &path, int &value)
{
    QFile file(path);
    if (!file.open(QIODevice::ReadOnly))
        return false;

    bool ok = false;
    value = QString::fromLatin1(file.readAll()).trimmed().toInt(&ok);
    return ok;
}

static bool runUtility(
    const QString &program,
    const QStringList &arguments,
    int timeoutMs,
    QString &standardOutput,
    QString &errorMessage)
{
    QProcess process;
    process.start(program, arguments);

    if (!process.waitForStarted(2000))
    {
        errorMessage = process.errorString();
        return false;
    }

    if (!process.waitForFinished(timeoutMs))
    {
        process.kill();
        process.waitForFinished();
        errorMessage = QStringLiteral("Command timed out");
        return false;
    }

    standardOutput = QString::fromLocal8Bit(process.readAllStandardOutput());
    errorMessage = QString::fromLocal8Bit(process.readAllStandardError()).trimmed();
    if (process.exitStatus() != QProcess::NormalExit || process.exitCode() != 0)
    {
        if (errorMessage.isEmpty())
            errorMessage = QStringLiteral("Command failed");
        return false;
    }

    return true;
}

static bool readDdcBrightness(
    const QString &ddcutilPath,
    int displayNumber,
    int &current,
    int &maximum,
    QString &errorMessage)
{
    QString output;
    if (!runUtility(
            ddcutilPath,
            {QStringLiteral("--display"), QString::number(displayNumber),
             QStringLiteral("getvcp"), QStringLiteral("10")},
            5000,
            output,
            errorMessage))
    {
        return false;
    }

    const QRegularExpression currentPattern(
        QStringLiteral("current\\s+value\\s*[:=]\\s*(\\d+)"),
        QRegularExpression::CaseInsensitiveOption);
    const QRegularExpression maximumPattern(
        QStringLiteral("max(?:imum)?\\s+value\\s*[:=]\\s*(\\d+)"),
        QRegularExpression::CaseInsensitiveOption);
    const auto currentMatch = currentPattern.match(output);
    const auto maximumMatch = maximumPattern.match(output);
    if (!currentMatch.hasMatch() || !maximumMatch.hasMatch())
    {
        errorMessage = QStringLiteral("Monitor did not report DDC/CI brightness values");
        return false;
    }

    current = currentMatch.captured(1).toInt();
    maximum = maximumMatch.captured(1).toInt();
    if (maximum <= 0)
    {
        errorMessage = QStringLiteral("Monitor reported an invalid DDC/CI brightness range");
        return false;
    }

    return true;
}

static bool findDdcBrightness(
    const QString &ddcutilPath,
    int &displayNumber,
    int &current,
    int &maximum,
    QString &errorMessage)
{
    QString output;
    if (!runUtility(
            ddcutilPath,
            {QStringLiteral("detect"), QStringLiteral("--brief")},
            7000,
            output,
            errorMessage))
    {
        return false;
    }

    const QRegularExpression displayPattern(
        QStringLiteral("Display\\s+(\\d+)"),
        QRegularExpression::CaseInsensitiveOption);
    auto matches = displayPattern.globalMatch(output);
    while (matches.hasNext())
    {
        const int candidate = matches.next().captured(1).toInt();
        if (readDdcBrightness(
                ddcutilPath,
                candidate,
                current,
                maximum,
                errorMessage))
        {
            displayNumber = candidate;
            return true;
        }
    }

    if (errorMessage.isEmpty())
        errorMessage = QStringLiteral("No DDC/CI monitor detected");
    return false;
}

static bool findXrandrOutput(
    const QString &xrandrPath,
    QString &outputName,
    double &brightness,
    QString &errorMessage)
{
    QString output;
    if (!runUtility(
            xrandrPath,
            {QStringLiteral("--verbose")},
            4000,
            output,
            errorMessage))
    {
        return false;
    }

    const QRegularExpression outputPattern(
        QStringLiteral("^(\\S+)\\s+(connected|disconnected)\\b(.*)$"));
    const QRegularExpression brightnessPattern(
        QStringLiteral("^\\s*Brightness:\\s*(\\d+(?:\\.\\d+)?)\\s*$"));
    QString firstConnected;
    QString primaryOutput;
    QString currentOutput;
    QHash<QString, double> outputBrightness;

    const QStringList lines = output.split(QLatin1Char('\n'));
    for (const QString &line : lines)
    {
        const auto outputMatch = outputPattern.match(line);
        if (outputMatch.hasMatch())
        {
            currentOutput.clear();
            if (outputMatch.captured(2) == QStringLiteral("connected"))
            {
                currentOutput = outputMatch.captured(1);
                if (firstConnected.isEmpty())
                    firstConnected = currentOutput;
                if (outputMatch.captured(3).contains(
                        QRegularExpression(QStringLiteral("\\bprimary\\b"))))
                {
                    primaryOutput = currentOutput;
                }
            }
            continue;
        }

        const auto brightnessMatch = brightnessPattern.match(line);
        if (!currentOutput.isEmpty() && brightnessMatch.hasMatch())
            outputBrightness.insert(currentOutput, brightnessMatch.captured(1).toDouble());
    }

    outputName = primaryOutput.isEmpty() ? firstConnected : primaryOutput;
    if (outputName.isEmpty())
    {
        errorMessage = QStringLiteral("No connected X11 display found");
        return false;
    }

    brightness = outputBrightness.value(outputName, 1.0);
    return true;
}

bool SystemDiagnosis::refreshDisplayBrightness()
{
#ifdef Q_OS_LINUX
    m_brightnessBackend = BrightnessBackend::None;
    m_displayBrightnessFilePath.clear();
    m_xrandrOutputName.clear();
    m_maxDisplayBrightness = 0;

    const QDir backlightDirectory(QStringLiteral("/sys/class/backlight"));
    const QStringList devices =
        backlightDirectory.entryList(
            QDir::Dirs | QDir::NoDotAndDotDot,
            QDir::Name);

    for (const QString &device : devices)
    {
        const QString devicePath = backlightDirectory.filePath(device);
        const QString brightnessFile =
            QDir(devicePath).filePath(QStringLiteral("brightness"));
        const QString maxBrightnessFile =
            QDir(devicePath).filePath(QStringLiteral("max_brightness"));

        int currentBrightness = 0;
        int maxBrightness = 0;
        if (!readIntegerFile(brightnessFile, currentBrightness)
            || !readIntegerFile(maxBrightnessFile, maxBrightness)
            || maxBrightness <= 0)
        {
            continue;
        }

        m_displayBrightnessFilePath = brightnessFile;
        m_maxDisplayBrightness = maxBrightness;
        m_displayBrightness = qBound(
            0,
            qRound(currentBrightness * 100.0 / maxBrightness),
            100);
        m_displayBrightnessAvailable = true;
        m_brightnessBackend = BrightnessBackend::Sysfs;
        m_displayBrightnessStatus = QStringLiteral("Display brightness control ready");
        emit displayBrightnessChanged();
        return true;
    }

    m_ddcutilPath = QStandardPaths::findExecutable(QStringLiteral("ddcutil"));
    QString ddcError;
    int displayNumber = 0;
    int currentBrightness = 0;
    int maxBrightness = 0;
    if (!m_ddcutilPath.isEmpty()
        && findDdcBrightness(
            m_ddcutilPath,
            displayNumber,
            currentBrightness,
            maxBrightness,
            ddcError))
    {
        m_ddcDisplayNumber = displayNumber;
        m_maxDisplayBrightness = maxBrightness;
        m_displayBrightness = qBound(
            0,
            qRound(currentBrightness * 100.0 / maxBrightness),
            100);
        m_displayBrightnessAvailable = true;
        m_brightnessBackend = BrightnessBackend::DdcUtil;
        m_displayBrightnessStatus = QStringLiteral("HDMI monitor hardware control ready (DDC/CI)");
        emit displayBrightnessChanged();
        return true;
    }

    m_xrandrPath = QStandardPaths::findExecutable(QStringLiteral("xrandr"));
    const bool runningWayland =
        qEnvironmentVariable("XDG_SESSION_TYPE").compare(
            QStringLiteral("wayland"),
            Qt::CaseInsensitive) == 0;
    QString xrandrError;
    QString outputName;
    double xrandrBrightness = 1.0;
    if (!runningWayland
        && !m_xrandrPath.isEmpty()
        && findXrandrOutput(
            m_xrandrPath,
            outputName,
            xrandrBrightness,
            xrandrError))
    {
        m_xrandrOutputName = outputName;
        m_displayBrightness = qBound(
            1,
            qRound(xrandrBrightness * 100.0),
            100);
        m_displayBrightnessAvailable = true;
        m_brightnessBackend = BrightnessBackend::Xrandr;
        m_displayBrightnessStatus =
            QStringLiteral("Software brightness control ready (X11)");
        emit displayBrightnessChanged();
        return true;
    }

    m_displayBrightnessAvailable = false;
    if (m_ddcutilPath.isEmpty())
    {
        m_displayBrightnessStatus =
            QStringLiteral("HDMI brightness needs DDC/CI with ddcutil, or an X11 session");
    }
    else if (!ddcError.isEmpty())
    {
        m_displayBrightnessStatus =
            QStringLiteral("DDC/CI unavailable: %1").arg(ddcError);
    }
    else
    {
        m_displayBrightnessStatus =
            QStringLiteral("No DDC/CI monitor or usable X11 display found");
    }
#else
    m_brightnessBackend = BrightnessBackend::None;
    m_displayBrightnessFilePath.clear();
    m_maxDisplayBrightness = 0;
    m_displayBrightnessAvailable = false;
    m_displayBrightnessStatus =
        QStringLiteral("Display brightness control is available on Raspberry Pi only");
#endif

    emit displayBrightnessChanged();
    return false;
}

bool SystemDiagnosis::setDisplayBrightness(int percent)
{
    if (percent < 0 || percent > 100)
    {
        m_displayBrightnessStatus =
            QStringLiteral("Brightness must be between 0 and 100 percent");
        emit displayBrightnessChanged();
        return false;
    }

    if (m_brightnessBackend == BrightnessBackend::None
        && !refreshDisplayBrightness())
    {
        return false;
    }

    if (m_brightnessBackend == BrightnessBackend::DdcUtil)
    {
        const qint64 hardwareValue =
            (static_cast<qint64>(percent) * m_maxDisplayBrightness + 50) / 100;
        QString output;
        QString errorMessage;
        if (!runUtility(
                m_ddcutilPath,
                {QStringLiteral("--display"), QString::number(m_ddcDisplayNumber),
                 QStringLiteral("setvcp"), QStringLiteral("10"),
                 QString::number(hardwareValue)},
                7000,
                output,
                errorMessage))
        {
            m_displayBrightnessStatus =
                QStringLiteral("Cannot set HDMI brightness through DDC/CI: %1")
                    .arg(errorMessage);
            qWarning() << m_displayBrightnessStatus;
            emit displayBrightnessChanged();
            return false;
        }

        int actualBrightness = static_cast<int>(hardwareValue);
        int maximum = m_maxDisplayBrightness;
        if (readDdcBrightness(
                m_ddcutilPath,
                m_ddcDisplayNumber,
                actualBrightness,
                maximum,
                errorMessage))
        {
            m_maxDisplayBrightness = maximum;
        }

        m_displayBrightness = qBound(
            0,
            qRound(actualBrightness * 100.0 / m_maxDisplayBrightness),
            100);
        m_displayBrightnessStatus =
            QStringLiteral("HDMI monitor brightness set to %1% (DDC/CI)")
                .arg(m_displayBrightness);
        emit displayBrightnessChanged();
        return true;
    }

    if (m_brightnessBackend == BrightnessBackend::Xrandr)
    {
        const QString xrandrBrightness =
            QString::number(qMax(0.01, percent / 100.0), 'f', 2);
        QString output;
        QString errorMessage;
        if (!runUtility(
                m_xrandrPath,
                {QStringLiteral("--output"), m_xrandrOutputName,
                 QStringLiteral("--brightness"), xrandrBrightness},
                4000,
                output,
                errorMessage))
        {
            m_displayBrightnessStatus =
                QStringLiteral("Cannot set X11 display brightness: %1")
                    .arg(errorMessage);
            qWarning() << m_displayBrightnessStatus;
            emit displayBrightnessChanged();
            return false;
        }

        m_displayBrightness = percent;
        m_displayBrightnessStatus =
            QStringLiteral("Software brightness set to %1% (X11)")
                .arg(m_displayBrightness);
        emit displayBrightnessChanged();
        return true;
    }

    const qint64 hardwareValue =
        (static_cast<qint64>(percent) * m_maxDisplayBrightness + 50) / 100;
    QFile brightnessFile(m_displayBrightnessFilePath);
    if (!brightnessFile.open(QIODevice::WriteOnly))
    {
        m_displayBrightnessStatus =
            QStringLiteral("Cannot write display brightness: %1")
                .arg(brightnessFile.errorString());
        qWarning() << m_displayBrightnessStatus;
        emit displayBrightnessChanged();
        return false;
    }

    const QByteArray value = QByteArray::number(hardwareValue);
    if (brightnessFile.write(value) != value.size())
    {
        m_displayBrightnessStatus =
            QStringLiteral("Failed to write display brightness: %1")
                .arg(brightnessFile.errorString());
        qWarning() << m_displayBrightnessStatus;
        emit displayBrightnessChanged();
        return false;
    }

    int actualBrightness = static_cast<int>(hardwareValue);
    readIntegerFile(m_displayBrightnessFilePath, actualBrightness);
    m_displayBrightness = qBound(
        0,
        qRound(actualBrightness * 100.0 / m_maxDisplayBrightness),
        100);
    m_displayBrightnessStatus =
        QStringLiteral("Display brightness set to %1%").arg(m_displayBrightness);
    emit displayBrightnessChanged();
    return true;
}

// ===== HELPER: run a bash command and return trimmed stdout =====
static QString runCommand(const QString &cmd)
{
    QProcess p;
    p.start("bash", {"-c", cmd});
    p.waitForFinished(5000);   // 5s timeout — safe for Pi
    return p.readAllStandardOutput().trimmed();
}

void SystemDiagnosis::update()
{
#ifdef Q_OS_LINUX

    // =========================================================
    // RAM  —  read directly from /proc/meminfo (no external tool)
    // =========================================================
    QString ramOut = runCommand(
        "awk '/MemTotal:/{t=$2} /MemAvailable:/{a=$2} "
        "END{printf \"%.2f %.2f\", (t-a)/1048576, t/1048576}' "
        "/proc/meminfo"
        );

    QStringList ramParts = ramOut.split(" ");
    if (ramParts.size() >= 2) {
        m_ramUsed  = ramParts[0].toDouble();
        m_ramTotal = ramParts[1].toDouble();
    }

    m_ram = QString::number(m_ramUsed,  'f', 2) + " GB / " +
            QString::number(m_ramTotal, 'f', 2) + " GB";

    // =========================================================
    // STORAGE  —  df -BG works on all Raspberry Pi OS versions
    // =========================================================
    QString storageOut = runCommand(
        "df -BG / | awk 'NR==2 {"
        "  gsub(\"G\",\"\",$2); gsub(\"G\",\"\",$3);"
        "  printf \"%.2f %.2f\", $3+0, $2+0"
        "}'"
        );

    QStringList storageParts = storageOut.split(" ");
    if (storageParts.size() >= 2) {
        m_memUsed  = storageParts[0].toDouble();
        m_memTotal = storageParts[1].toDouble();
    }

    m_mem = QString::number(m_memUsed,  'f', 2) + " GB / " +
            QString::number(m_memTotal, 'f', 2) + " GB";

    // =========================================================
    // INPUT VOLTAGE — use an explicitly identified power-supply sensor.
    // Raspberry Pi firmware does not expose a numeric 5 V input reading.
    // =========================================================
    QString voltageOut = runCommand(
        "for supply in /sys/class/power_supply/*; do "
        "  [ -d \"$supply\" ] || continue; "
        "  type=$(cat \"$supply/type\" 2>/dev/null); "
        "  case \"$type\" in USB|Mains) "
        "    if [ -r \"$supply/voltage_now\" ]; then "
        "      awk '{printf \"%.3f\", $1 / 1000000}' \"$supply/voltage_now\"; "
        "      exit; "
        "    fi ;; "
        "  esac; "
        "done"
        );

    bool voltageOk = false;
    const double voltage = voltageOut.toDouble(&voltageOk);
    if (voltageOk && voltage > 0.0) {
        m_inputVoltageValue = voltage;
        m_inputVoltage = QString::number(voltage, 'f', 2) + " V";
    } else {
        m_inputVoltageValue = -1.0;
        m_inputVoltage = "Not available";
    }

    const QString throttleOut = runCommand(
        "if command -v vcgencmd >/dev/null 2>&1; then vcgencmd get_throttled; fi"
        );
    const QRegularExpression throttlePattern("throttled=0x([0-9a-fA-F]+)");
    const QRegularExpressionMatch throttleMatch = throttlePattern.match(throttleOut);
    bool throttleOk = false;
    const uint throttleFlags = throttleMatch.hasMatch()
                                   ? throttleMatch.captured(1).toUInt(&throttleOk, 16)
                                   : 0;
    m_voltageStatusAvailable = throttleOk;
    m_undervoltageDetected = throttleOk && (throttleFlags & 0x1);
    m_undervoltageOccurred = throttleOk && (throttleFlags & 0x10000);

    // =========================================================
    // TEMPERATURE
    // =========================================================
    QString tempOut = runCommand(
        "if command -v vcgencmd >/dev/null 2>&1; then "
        "    vcgencmd measure_temp | sed \"s/temp=//;s/'C//\"; "
        "elif [ -f /sys/class/thermal/thermal_zone0/temp ]; then "
        "    awk '{printf \"%.1f\", $1/1000}' "
        "        /sys/class/thermal/thermal_zone0/temp; "
        "elif [ -f /sys/class/thermal/thermal_zone1/temp ]; then "
        "    awk '{printf \"%.1f\", $1/1000}' "
        "        /sys/class/thermal/thermal_zone1/temp; "
        "else "
        "    echo \"-1\"; "
        "fi"
        );

    m_tempValue = tempOut.toDouble();

    if (m_tempValue <= 0)
        m_temp = "N/A";
    else
        m_temp = QString::number(m_tempValue, 'f', 1) + " °C";

#elif defined(Q_OS_MACOS)

    // =========================================================
    // RAM  —  vm_stat + sysctl
    // =========================================================
    QString ramOut = runCommand(
        "pagesize=$(vm_stat | awk '/page size/{print $8}');"
        "total=$(sysctl -n hw.memsize);"
        "free_p=$(vm_stat | awk '/Pages free:/{gsub(\".\",\"\",$3); print $3}');"
        "spec_p=$(vm_stat | awk '/Pages speculative:/{gsub(\".\",\"\",$3); print $3}');"
        "total_gb=$(echo \"scale=2; $total/1073741824\" | bc);"
        "free_gb=$(echo \"scale=2; ($free_p+$spec_p)*$pagesize/1073741824\" | bc);"
        "used_gb=$(echo \"scale=2; $total_gb-$free_gb\" | bc);"
        "echo \"$used_gb $total_gb\""
        );

    QStringList ramParts = ramOut.split(" ");

    if (ramParts.size() >= 2) {
        m_ramUsed  = ramParts[0].toDouble();
        m_ramTotal = ramParts[1].toDouble();
    }

    m_ram = QString::number(m_ramUsed,  'f', 2) + " GB / " +
            QString::number(m_ramTotal, 'f', 2) + " GB";

    // =========================================================
    // STORAGE
    // =========================================================
    QString storageOut = runCommand(
        "df -g / | awk 'NR==2 { printf \"%.2f %.2f\", $3, $2 }'"
        );

    QStringList storageParts = storageOut.split(" ");

    if (storageParts.size() >= 2) {
        m_memUsed  = storageParts[0].toDouble();
        m_memTotal = storageParts[1].toDouble();
    }

    m_mem = QString::number(m_memUsed,  'f', 2) + " GB / " +
            QString::number(m_memTotal, 'f', 2) + " GB";

    // =========================================================
    // TEMPERATURE
    // =========================================================
    m_tempValue = -1;
    m_temp = "N/A";
    m_inputVoltageValue = -1.0;
    m_inputVoltage = "Not available";
    m_undervoltageDetected = false;
    m_undervoltageOccurred = false;
    m_voltageStatusAvailable = false;

#endif

    emit dataChanged();
}
