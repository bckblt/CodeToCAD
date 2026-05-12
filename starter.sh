#!/bin/bash

# ==========================================
# Flutter Multi Run Script
# Ubuntu / Linux / macOS
# ==========================================

set -e

# ---------- Kontroller ----------
if ! command -v flutter &> /dev/null; then
    echo "Flutter kurulu degil!"
    exit 1
fi

if ! command -v adb &> /dev/null; then
    echo "ADB kurulu degil!"
    exit 1
fi

if [ ! -f "pubspec.yaml" ]; then
    echo "Bu klasor bir Flutter projesi degil!"
    exit 1
fi

# ---------- Yardimci Fonksiyonlar ----------

run_desktop() {
    OS_NAME=$(uname -s)

    if [ "$OS_NAME" = "Darwin" ]; then
        flutter run -d macos
    elif [ "$OS_NAME" = "Linux" ]; then
        flutter run -d linux
    else
        flutter run -d chrome
    fi
}

run_emulator() {
    EMULATOR_DEVICE=$(adb devices | awk '/emulator-.*device$/ {print $1}' | head -n 1)

    if [ -z "$EMULATOR_DEVICE" ]; then
        echo "Emulator bulunamadi!"
        exit 1
    fi

    flutter run -d "$EMULATOR_DEVICE"
}

run_usb() {
    USB_DEVICES=$(adb devices | awk '/device$/ && !/emulator-/ && !/:/ {print $1}')

    if [ -z "$USB_DEVICES" ]; then
        echo "USB cihaz bulunamadi!"
        exit 1
    fi

    for DEV_ID in $USB_DEVICES; do
        echo "Port yonlendirme: $DEV_ID"
        adb -s "$DEV_ID" reverse tcp:8000 tcp:8000
    done

    flutter run
}

pair_wifi_devices() {
    while true; do
        read -p "Eslestirme IP:Port (192.168.x.x:xxxxx): " PAIR_ADDRESS
        read -p "6 Haneli Kod: " PAIR_CODE

        adb pair "$PAIR_ADDRESS" "$PAIR_CODE"

        BASE_IP=$(echo "$PAIR_ADDRESS" | cut -d':' -f1)

        read -p "Baglanti Portu (Orn: 5555): " CONNECT_PORT

        adb connect "$BASE_IP:$CONNECT_PORT"

        read -p "Yeni cihaz eklensin mi? (e/h): " DEVAM

        if [ "$DEVAM" != "e" ]; then
            break
        fi
    done
}

run_wifi() {
    read -p "Yeni cihaz eslestirilecek mi? (e/h): " PAIR_SORU

    if [ "$PAIR_SORU" = "e" ]; then
        pair_wifi_devices
    fi

    WIFI_DEVICES=$(adb devices | awk '/:[0-9]+.*device$/ {print $1}')

    if [ -z "$WIFI_DEVICES" ]; then
        echo "Kablosuz cihaz bulunamadi!"
        exit 1
    fi

    DEVICE_COUNT=0

    for DEV_ID in $WIFI_DEVICES; do
        echo "Port yonlendirme: $DEV_ID"
        adb -s "$DEV_ID" reverse tcp:8000 tcp:8000
        DEVICE_COUNT=$((DEVICE_COUNT + 1))
    done

    if [ "$DEVICE_COUNT" -gt 1 ]; then
        flutter run -d all
    else
        flutter run -d $(echo "$WIFI_DEVICES" | head -n 1)
    fi
}

# ---------- Menu ----------

echo ""
echo "Flutter Calistirma Menusu"
echo "--------------------------"
echo "1) Masaustu Uygulamasi"
echo "2) Emulator"
echo "3) USB Baglanti"
echo "4) Wi-Fi Baglanti"
echo ""

read -p "Secim (1/2/3/4): " SECIM

case $SECIM in
    1)
        run_desktop
        ;;
    2)
        run_emulator
        ;;
    3)
        run_usb
        ;;
    4)
        run_wifi
        ;;
    *)
        echo "Hatali secim!"
        exit 1
        ;;
esac