package com.yompix.echo.core;

/** Прямая связь с соседним телефоном: Bluetooth, Wi-Fi, а позже — LoRa. send не должен блокировать. */
public interface Link {
    void send(byte[] frame);
    /** Сколько кадров ещё не ушло. */
    int pending();
}
