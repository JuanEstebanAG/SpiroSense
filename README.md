# 🫁 SpiroSense — Espirómetro clínico con ESP32-S3 y tubo Venturi

![ESP32-S3](https://img.shields.io/badge/ESP32--S3-E7352C?style=flat&logo=espressif&logoColor=white) ![Arduino C++](https://img.shields.io/badge/Arduino%20C++-00979D?style=flat&logo=arduino&logoColor=white) ![HTML/JS](https://img.shields.io/badge/HTML/JS-E34F26?style=flat&logo=html5&logoColor=white) ![OpenSCAD](https://img.shields.io/badge/OpenSCAD-F9D72C?style=flat&logo=openscad&logoColor=white)

Espirómetro de bajo costo desarrollado en el **Laboratorio de Sensores (Práctica 9: humedad y presión)**. Mide el flujo respiratorio con un **tubo Venturi** y un sensor de **presión diferencial MPXV7007DP**, calcula volumen y parámetros espirométricos, y muestra los resultados en una pantalla OLED y en un **monitor web en tiempo real**.

## ✨ Qué hace
- Calcula el **flujo de aire** a partir de la diferencia de presión del Venturi (ecuación de Bernoulli) y lo integra para obtener **volumen**.
- Mide **temperatura y humedad** del aire espirado con un **DHT22** integrado en el canal de aire.
- Muestra resultados en una **OLED 128×32** e indica el estado con un **LED RGB (NeoPixel)**.
- Incluye un **modo simulación** para probar sin hardware.
- Carcasa y tubo **diseñados en OpenSCAD / Fusion 360** e impresos en 3D.

## 🧩 Hardware
| Componente | Pin ESP32-S3 |
|---|---|
| MPXV7007DP (presión diferencial) | GPIO 14 |
| DHT22 | GPIO 5 |
| OLED SSD1306 (I²C) | SDA 8 · SCL 9 |
| NeoPixel integrado | GPIO 48 |

## 📁 Estructura
```
firmware/espirometro_clinico/   Firmware final (Arduino / ESP32-S3)
firmware/prototipo_inicial/     Primera versión del prototipo
web/index.html                  Monitor en vivo del espirómetro
cad/                            Tubo Venturi y carcasa (.scad, .stl, Fusion 360)
docs/                           Manual de ensamblaje, reporte y sustentación
```

## 🚀 Uso
1. Imprime `cad/venturi_tube.stl`, `cad/casing_base.stl` y `cad/casing_cover.stl` y ensambla siguiendo `docs/manual_de_ensamblaje.md`.
2. Instala las librerías `DHT sensor library`, `Adafruit SSD1306`, `Adafruit GFX` y `Adafruit NeoPixel`.
3. Carga `firmware/espirometro_clinico/espirometro_clinico.ino` en el ESP32-S3.

---

Hecho por [Juan Esteban Artunduaga](https://github.com/JuanEstebanAG) · Bioingeniería, Universidad de Antioquia.
