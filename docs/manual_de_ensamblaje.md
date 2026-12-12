# Manual de Ensamblaje y Conexión: Espirómetro Integrado


Este manual describe en detalle cómo se imprimen, ensamblan y conectan los componentes electrónicos y neumáticos del espirómetro utilizando los tres archivos OpenSCAD diseñados a medida:

1. **[venturi_tube.scad](../cad/venturi_tube.scad)**: Tubo Venturi con plataforma integrada, tomas de presión perforadas y alojamiento hermético del sensor DHT22.
2. **[casing_base.scad](../cad/casing_base.scad)**: Base de la caja que contiene los soportes internos, guías del ESP32-S3, el sensor de presión y orificios de paso.
3. **[casing_cover.scad](../cad/casing_cover.scad)**: Tapa superior con bezel para la pantalla OLED 0.96", rejillas de ventilación y logotipo grabado.

---

## 📐 Distribución Física de Componentes y Visualización

El sistema está diseñado para integrarse de forma compacta en un solo cuerpo, ocultando todo el cableado y mangueras en el interior de la caja para un acabado estético limpio y robusto.

```
       [   TAPA SUPERIOR   ] ➔ Pantalla OLED visible al frente y rejilla ventilación
      =======================
       [ BASE DE LA CAJA  ] ➔ Aloja ESP32-S3, MPXV7007DP y DHT22 (protegido adentro)
      =======================
   [--- PLATAFORMA DE MONTAJE ---]
   [       TUBO VENTURI          ] ➔ Canal de aire, tomas de presión y ventana DHT22
```

### 1. Integración del Sensor de Humedad (DHT22) ➔ ¡Completamente Oculto!
Para evitar que el sensor quede flotando por fuera ("feo"), el diseño lo integra por completo dentro de la caja electrónica:
* El DHT22 se coloca en un **compartimento específico en la esquina trasera de la base de la caja**.
* El fondo de la caja tiene una ventana rectangular que coincide exactamente con una ventana en la plataforma del Tubo Venturi.
* Al montar la caja sobre el tubo, la cara frontal del DHT22 (la rejilla blanca) pasa a través de la ventana y queda sellada directamente sobre el canal de aire del Venturi, midiendo la temperatura y humedad del aire exhalado de forma directa.
* Todos los cables del DHT22 y el cuerpo del sensor quedan **dentro de la caja**, protegidos de golpes y ocultos a la vista.

### 2. Medición Neumática de Presión (Válvulas)
* El tubo Venturi tiene dos válvulas de **3.3 mm de diámetro exterior** impresas directamente sobre el tubo que atraviesan la pared hasta llegar al diámetro interno ($D_1$ y $D_2$).
* La base de la caja tiene dos orificios de paso. Al acoplar la caja sobre el tubo Venturi, las dos tomas cilíndricas del tubo **pasan a través de la base y sobresalen 6 mm dentro de la caja**.
* El sensor de presión diferencial MPXV7007DP se inserta a presión en un soporte interno de la caja base justo al lado de estas tomas.
* Conectas tus **tubitos de silicona reales** (cortados a una longitud de unos $1.5\text{ a }2.0\text{ cm}$) desde los extremos de las tomas del tubo (que ahora están dentro de la caja) directamente a los dos puertos del MPXV7007DP.

### 3. Pantalla OLED y su Visualización
* La pantalla OLED de 0.96" se monta en la **tapa superior** (`casing_cover.scad`).
* Por la parte trasera (interior) de la tapa, hay un rebaje de $27.7\text{ mm} \times 27.7\text{ mm}$ con una profundidad de $1.2\text{ mm}$. El módulo de la pantalla se coloca en ese bolsillo boca abajo.
* El vidrio activo de la pantalla OLED sobresale hacia el frente a través de una ventana recortada de $22.0\text{ mm} \times 11.5\text{ mm}$. Esto hace que la pantalla quede al ras de la tapa, ofreciendo una visualización limpia y premium.

### 4. Conexión del Cable de Alimentación / UART al PC
* El ESP32-S3 DevKit se monta sobre rieles esquineros en el lado derecho de la caja base, elevados $4\text{ mm}$ del suelo para dejar espacio a los cables inferiores.
* El puerto USB-C (o micro-USB) del ESP32-S3 apunta hacia la pared delantera de la caja (la más alejada del sensor de presión).
* La caja base cuenta con una **ranura de puerto pasante de $12\text{ mm} \times 8\text{ mm}$** en su pared. El cable USB desde tu PC entra por este recorte y se conecta directamente al ESP32-S3, brindándole voltaje y comunicación serial UART simultáneamente.

---

## 🔧 Paso a Paso del Ensamblaje Físico

Una vez impresas las tres piezas en PLA o PETG (ver parámetros de impresión abajo):

1. **Montaje del DHT22:**
   * Inserta el sensor DHT22 en su compartimento trasero en la base de la caja, apuntando la rejilla hacia la ventana del fondo. Puedes aplicar una pequeña junta de gomaespuma fina o silicona caliente alrededor del borde para asegurar un sello 100% hermético contra el tubo Venturi.
2. **Montaje del Sensor de Presión:**
   * Introduce el MPXV7007DP en su respectivo compartimento a presión al lado izquierdo. Sus pines y tomas quedarán apuntando hacia arriba.
3. **Unión de la Caja al Tubo Venturi:**
   * Coloca la base de la caja sobre la plataforma del Tubo Venturi. Asegúrate de que las tomas cilíndricas del tubo pasen por los orificios del fondo y que el DHT22 encaje en la ventana.
   * Utiliza **4 tornillos M3 de cabeza avellanada** cortos (aprox. $6\text{ mm}$ a $8\text{ mm}$ de largo) y atorníllalos desde adentro de la caja hacia la plataforma del tubo Venturi. Las cabezas quedarán ocultas en el fondo.
4. **Conexión Neumática:**
   * Corta dos trozos de manguera de silicona de $1.5\text{ cm}$.
   * Inserta un extremo en la toma de presión que sobresale en el fondo de la caja y el otro en la toma correspondiente del MPXV7007DP (Toma entrada ➔ Puerto 1, Toma garganta ➔ Puerto 2).
5. **Colocación y Cableado del ESP32-S3:**
   * Apoya el ESP32-S3 sobre los rieles esquineros. Su puerto USB debe quedar perfectamente alindado con la ventana del extremo.
   * Realiza las conexiones eléctricas soldando o con cables Dupont cortos:
     * **Sensor de Presión:** VCC (5V), GND, VOUT (Pin ADC de tu ESP32-S3, por ejemplo, GPIO 1).
     * **DHT22:** VCC (3.3V), GND, DATA (GPIO 4 con resistencia pull-up de 4.7k a 10k externa, o habilitando la resistencia pull-up interna del ESP32-S3 por código).
     * **Pantalla OLED:** VCC (3.3V), GND, SCL (GPIO de I2C SCL), SDA (GPIO de I2C SDA).
6. **Cierre de la Tapa:**
   * Encaja la pantalla OLED en el bolsillo trasero de la tapa y conéctale sus 4 cables de comunicación.
   * Coloca la tapa sobre la base. El labio interno guiará el cierre.
   * Fíjala firmemente utilizando **4 tornillos pequeños M2** en las esquinas. Las cabezas quedarán al ras de la superficie gracias al avellanado superior.

---

## 🖨️ Recomendaciones de Impresión 3D

* **Tubo Venturi (`venturi_tube.scad`):**
  * **Orientación:** Imprímelo de forma **vertical** (con la entrada o salida plana asentada en la cama). Esto garantiza que el cilindro interno sea perfectamente circular y los conos convergente/divergente se impriman sin necesidad de soporte interno.
  * **Paredes:** Configura al menos **3 a 4 perímetros (muros)** en tu laminador para asegurar que las paredes sean 100% herméticas al aire.
  * **Relleno:** 100% de densidad en la sección de las tomas y bridas para máxima resistencia.
* **Carcasa Base (`casing_base.scad`) y Tapa (`casing_cover.scad`):**
  * Imprímelas planas sobre su base. No requieren soportes de impresión (las ranuras de ventilación y puerto USB están diseñadas como puentes cortos que la impresora realiza sin problemas).
