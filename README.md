# ATmega32 Temperature-Controlled Fan System

This repository contains a project developed in **Assembly Language** for the **ATmega32** microcontroller. The system automates fan speed control based on real-time temperature readings.

## Components
* **Microcontroller:** ATmega32 (AVR Architecture)
* **Sensor:** LM35 Temperature Sensor (Analog Input)
* **Output:** LCD (16x2) for Temperature Display
* **Actuator:** DC Fan via Motor Driver (L293D or similar)

## Logic
The system reads the analog voltage from the LM35, converts it using the ATmega32's internal ADC, and adjusts the fan speed based on the following thresholds:
* **OFF:** Temperature is below the minimum threshold.
* **LOW Speed:** Initial cooling required.
* **MED Speed:** Moderate temperature detected.
* **HIGH Speed:** Maximum cooling activated for high temperatures.

The current temperature and fan status are updated in real-time on the LCD.
---
*Developed as part of my Microprocessor interfacing and programing Project.*
