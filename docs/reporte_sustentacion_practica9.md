# Reporte Técnico y de Sustentación: Práctica 9
## Espirómetro Clínico Basado en Tubo Venturi y ESP32-S3
**Facultad de Ingeniería - Bioingeniería**
**Universidad de Antioquia (UdeA)**

Este documento consolida la fundamentación física, matemática, de hardware, y los fundamentos morfofisiológicos necesarios para la sustentación y defensa de la Práctica 9 de Sensores (Humedad y Presión).

---

## 1. Fundamentos Teóricos y Fluidodinámicos

El espirómetro desarrollado basa su funcionamiento en la **dinámica de fluidos**, combinando la ecuación de conservación de la masa (continuidad) y el teorema de conservación de la energía en fluidos (ecuación de Bernoulli).

### 1.1 Ecuación de Continuidad
Para un fluido incompresible (como el aire a bajas velocidades en el espirómetro) que fluye a través de un tubo con sección transversal variable, el caudal volumétrico ($Q$, en $\text{m}^3/\text{s}$) debe ser constante en cualquier sección del tubo:

$$Q = A_1 \cdot v_1 = A_2 \cdot v_2$$

Donde:
* $A_1, A_2$: Áreas de la sección de entrada y de la garganta ($\text{m}^2$).
* $v_1, v_2$: Velocidades del flujo de aire en la entrada y en la garganta ($\text{m/s}$).

Dado que el diámetro de la garganta es menor que el de entrada ($D_2 < D_1 \Rightarrow A_2 < A_1$), la velocidad del fluido debe aumentar en la garganta para mantener el flujo constante ($v_2 > v_1$).

### 1.2 Ecuación de Bernoulli e Instrumento Venturi
La ecuación de Bernoulli para flujo horizontal sin fricción establece que la energía total del fluido es constante:

$$P_1 + \frac{1}{2}\rho v_1^2 = P_2 + \frac{1}{2}\rho v_2^2$$

Donde $\rho$ es la densidad del aire ($\text{kg/m}^3$), y $P_1, P_2$ son las presiones estáticas en la entrada y la garganta respectivamente. 

Al aumentar la velocidad en la garganta ($v_2$), la presión estática en ese punto debe disminuir ($P_2 < P_1$). La diferencia de presión ($\Delta P = P_1 - P_2$) es proporcional al cuadrado del flujo de aire.

Despejando las velocidades utilizando la ecuación de continuidad ($v_1 = v_2 \frac{A_2}{A_1}$), obtenemos la expresión analítica del **Caudal Volumétrico ($Q$)**:

$$Q = A_1 \sqrt{\frac{2(P_1 - P_2)}{\rho \left[ \left(\frac{A_1}{A_2}\right)^2 - 1 \right]}} = K \cdot \sqrt{\Delta P}$$

Donde $K$ es la **Constante del Tubo Venturi**, que depende de la geometría del tubo y la densidad del aire:

$$K = \frac{A_1}{\sqrt{\rho \left[ \left(\frac{A_1}{A_2}\right)^2 - 1 \right]}} = \frac{C_d \cdot A_1 \cdot A_2}{\sqrt{\frac{1}{2} \rho (A_1^2 - A_2^2)}}$$

---

## 2. Cálculos de Diseño e Implementación

### 2.1 Constante Geométrica del Tubo Venturi
De acuerdo con las dimensiones físicas del prototipo:
* Diámetro de entrada ($D_1$): $2.7\text{ cm} = 0.027\text{ m}$
* Diámetro de la garganta ($D_2$): $1.7\text{ cm} = 0.017\text{ m}$

1. **Cálculo de áreas:**
   $$A_1 = \pi \left(\frac{0.027}{2}\right)^2 \approx 5.725 \times 10^{-4}\text{ m}^2 = 5.725\text{ cm}^2$$
   $$A_2 = \pi \left(\frac{0.017}{2}\right)^2 \approx 2.269 \times 10^{-4}\text{ m}^2 = 2.269\text{ cm}^2$$

2. **Relación de áreas:**
   $$\left(\frac{A_1}{A_2}\right)^2 = \left(\frac{5.725}{2.269}\right)^2 \approx (2.523)^2 \approx 6.366$$
   $$\left(\frac{A_1}{A_2}\right)^2 - 1 = 6.366 - 1 = 5.366$$

3. **Cálculo del Caudal ($Q$) con densidad nominal del aire ($\rho_0 = 1.204\text{ kg/m}^3$ a 20°C):**
   $$Q = (5.725 \times 10^{-4}) \sqrt{\frac{2 \cdot \Delta P}{1.204 \cdot 5.366}} = (5.725 \times 10^{-4}) \sqrt{0.3095 \cdot \Delta P}$$
   $$Q = (5.725 \times 10^{-4}) \cdot 0.5564 \cdot \sqrt{\Delta P} \approx 3.185 \times 10^{-4} \sqrt{\Delta P}$$

Este valor teórico justifica directamente la constante utilizada en el software:
$$\text{VENTURI\_CONST} \approx 0.000316\text{ m}^3/(\text{s}\cdot\sqrt{\text{Pa}})$$

*Nota: En el firmware final del ESP32-S3, en lugar de usar un valor estático, el caudal se calcula dinámicamente utilizando la densidad del aire en tiempo real obtenida a partir de las mediciones de temperatura y humedad del DHT22.*

---

### 2.2 Acondicionamiento de Señal Neumática y Eléctrica

El sensor **MPXV7007DP** entrega un voltaje analógico proporcional a la presión diferencial. Su rango de salida de $0.5\text{ V}$ a $4.5\text{ V}$ excede el rango máximo seguro del ADC del ESP32-S3 (aproximadamente $3.1\text{ V}$ / $3.3\text{ V}$). Para proteger la entrada y aprovechar la máxima resolución del microcontrolador, se implementó el circuito que se detalla en el diagrama técnico `Práctica 9.jpeg`.

```
                  +5V
                   |
             +-----------+
             |MPXV7007DP |
             |    Vout   |---+
             +-----------+   |
                             [R1 = 10k]
                             |
                             +------> Entrada ADC (ESP32-S3 Pin 14)
                             |
                             [R2 = 15k]  || C = 1uF (Filtro Paso Bajo)
                             |           ||
                            GND---------GND
```

1. **Factor de Atenuación del Divisor de Voltaje:**
   $$\text{DIVIDER\_FACTOR} = \frac{R_2}{R_1 + R_2} = \frac{15\text{ k}\Omega}{10\text{ k}\Omega + 15\text{ k}\Omega} = 0.6$$
   * Tensión en reposo ($0\text{ kPa} \rightarrow 2.5\text{ V}$): $2.5\text{ V} \times 0.6 = 1.5\text{ V}$ (Seguro para el ESP32-S3).
   * Tensión máxima ($+7\text{ kPa} \rightarrow 4.5\text{ V}$): $4.5\text{ V} \times 0.6 = 2.7\text{ V}$ (Dentro del límite de entrada del ADC).

2. **Cálculo del Filtro Paso Bajo Antialiasing (Hardware):**
   El filtro RC pasivo atenúa ruidos de alta frecuencia procedentes de turbulencias y vibraciones.
   * **Resistencia equivalente de Thévenin ($R_{\text{th}}$):**
     $$R_{\text{th}} = \frac{R_1 \cdot R_2}{R_1 + R_2} = \frac{10\text{ k}\Omega \cdot 15\text{ k}\Omega}{10\text{ k}\Omega + 15\text{ k}\Omega} = 6\text{ k}\Omega$$
   * **Frecuencia de corte ($f_c$):**
     Con un capacitor comercial de $C = 1\ \mu\text{F}$:
     $$f_c = \frac{1}{2\pi \cdot R_{\text{th}} \cdot C} = \frac{1}{2\pi \cdot 6000\ \Omega \cdot 10^{-6}\text{ F}} \approx 26.5\text{ Hz}$$
     Esta frecuencia es óptima, ya que las señales respiratorias humanas útiles rara vez superan los $15\text{ Hz}$, lo que evita el efecto de aliasing y elimina el ruido de red eléctrica de 60Hz.

---

## 3. Hoja de Datos y Aspectos de Operación de los Sensores

### 3.1 Sensor de Presión Diferencial MPXV7007DP
* **Fabricante:** NXP Semiconductors.
* **Principio de Operación:** Piezoresistivo de silicio. Utiliza una galga extensométrica de esfuerzo cortante ("shear stress") integrada monolíticamente sobre el diafragma de silicio, con acondicionador y compensación térmica interna.
* **Rango de Medición:** $-7\text{ a }7\text{ kPa}$ ($\approx -70\text{ a }70\text{ cmH2O}$).
* **Voltaje de Operación:** $4.75\text{ a }5.25\text{ Vcc}$ ($5.0\text{ V}$ nominal).
* **Sensibilidad:** $286\text{ mV/kPa}$.
* **Ecuación de Transferencia Nominal:**
  $$V_{\text{out}} = V_s \times (0.057 \cdot P + 0.5) \pm \text{Error}$$
  Donde $V_s$ es la alimentación del sensor ($5\text{ V}$) y $P$ es la presión en $\text{kPa}$.
* **Identificación de Puertos:**
  * **Puerto 1 (P1, lado de la marca):** Lado de sobrepresión. Contiene un gel de fluorosilicona protector contra la humedad que aísla los terminales del chip.
  * **Puerto 2 (P2, lado de la aguja):** Lado de vacío/presión negativa.

---

### 3.2 Sensor de Humedad y Temperatura DHT22 (AM2302)
* **Principio de Medición:** Humedad mediante sensor capacitivo de polímero dieléctrico; temperatura mediante termistor NTC.
* **Rango de Medición:** Humedad $0\% - 100\%$ HR ($\pm 2\%$); temperatura $-40\text{ a }80^\circ\text{C}$ ($\pm 0.5^\circ\text{C}$).
* **Voltaje de Operación:** $3.3\text{ V a }6.0\text{ V}$.
* **Protocolo de Comunicación:** Propietario "One-Wire" de bus único (no compatible con 1-Wire de Dallas). Utiliza una línea bidireccional donde el microcontrolador inicia la solicitud enviando un pulso en bajo durante $1\text{ ms} - 10\text{ ms}$.
* **Tiempos de respuesta:** Requiere al menos $2\text{ segundos}$ entre lecturas consecutivas para evitar autocalentamiento y lecturas desactualizadas.

#### Explicación y Cálculo del Checksum (Trama de Datos DHT22/11)
El sensor envía una trama digital de **40 bits** (5 bytes) transmitidos en orden MSB (bit más significativo primero):

```
+------------------+------------------+------------------+------------------+------------------+
| Byte 0: RH Integ | Byte 1: RH Decim | Byte 2: T Integ  | Byte 3: T Decim  | Byte 4: Checksum |
+------------------+------------------+------------------+------------------+------------------+
```

El **Checksum** se calcula como la suma aritmética de los primeros 4 bytes de datos, truncada a 8 bits:
$$\text{Checksum} = (\text{Byte 0} + \text{Byte 1} + \text{Byte 2} + \text{Byte 3}) \pmod{256}$$

**Ejemplo de cálculo:**
Supongamos que recibimos la siguiente trama binaria desde el sensor:
* **Humedad (Byte 0 y 1):** `0000 0010 1000 1100` $\rightarrow 0x02, 0x8C$.
  * Valor de humedad recibido: $0x028C = 652 \Rightarrow 652 / 10 = 65.2\%$ HR.
* **Temperatura (Byte 2 y 3):** `0000 0001 0101 1111` $\rightarrow 0x01, 0x5F$.
  * Valor de temperatura recibido: $0x015F = 351 \Rightarrow 351 / 10 = 35.1^\circ\text{C}$.
* **Checksum Recibido (Byte 4):** `1110 1110` $\rightarrow 0xEE$.

*Verificación del Checksum en el microcontrolador:*
$$\text{Suma} = 0x02 + 0x8C + 0x01 + 0x5F = 0xEE$$
Como la suma calculada ($0xEE$) es idéntica al byte del Checksum recibido ($0xEE$), el microcontrolador da por **válida** la lectura y descarta errores de transmisión provocados por ruido en la línea.

---

## 4. Corrección Clínica BTPS (Fisiología Respiratoria)

El volumen de aire que medimos en el espirómetro está a condiciones ambientales de temperatura y humedad, conocidas como **ATPS** (*Ambient Temperature and Pressure, Saturated*). Sin embargo, el aire dentro de los pulmones está a condiciones corporales: temperatura interna de $37^\circ\text{C}$ y saturado de vapor de agua a esa temperatura, conocidas como **BTPS** (*Body Temperature and Pressure, Saturated*).

Al ser espirado, el aire se enfría y parte del vapor de agua se condensa. Esto reduce el volumen físico del gas debido a la Ley de Charles. Para corregir este error de medición y reflejar la verdadera capacidad pulmonar del paciente, el volumen medido debe ser multiplicado por el **Factor de Corrección BTPS**:

$$\text{Factor BTPS} = \frac{T_{\text{body}}}{T_{\text{ambient}}} \times \frac{P_{\text{atm}} - P_{\text{H2O, ambient}}}{P_{\text{atm}} - P_{\text{H2O, body}}}$$

Donde:
* $T_{\text{body}} = 37^\circ\text{C} + 273.15 = 310.15\text{ K}$.
* $T_{\text{ambient}} = T_{\text{dht}} + 273.15$ (medida por el DHT22).
* $P_{\text{atm}} = 85000\text{ Pa}$ (Presión barométrica promedio en Medellín).
* $P_{\text{H2O, body}} = 6270\text{ Pa}$ (Presión de saturación de vapor de agua a $37^\circ\text{C}$).
* $P_{\text{H2O, ambient}} = \frac{\text{HR}_{\text{dht}}}{100} \cdot P_{\text{sat}}(T_{\text{ambient}})$.

El software realiza esta corrección en tiempo real. Por ejemplo, a $24^\circ\text{C}$ y $60\%$ HR, el factor BTPS es aproximadamente **$1.08$**, lo que significa que el volumen pulmonar real del paciente es un $8\%$ mayor que el registrado físicamente por la contracción del gas frío en el tubo.

---

## 5. Fundamentos Morfofisiológicos y Aplicación Clínica

La espirometría es la prueba diagnóstica estándar para evaluar la función mecánica pulmonar. La realización de esta práctica permite verificar diversos parámetros morfofisiológicos:

### 5.1 Fases Mecánicas de la Ventilación
* **Inspiración Activa:** La contracción del diafragma (que desciende) y de los músculos intercostales externos (que elevan las costillas) aumenta el volumen de la cavidad torácica. Esto disminuye la presión alveolar por debajo de la atmosférica (creando una diferencia de presión negativa $\Delta P$), lo que fuerza la entrada de aire hacia los pulmones.
* **Espiración Forzada (Maniobra de Espirometría):** Es un proceso altamente activo. La contracción vigorosa de los músculos abdominales (que empujan las vísceras contra el diafragma) e intercostales internos provoca un aumento drástico de la presión intratorácica. Esto establece un fuerte gradiente de presión positiva con respecto a la atmósfera ($\Delta P$), expulsando el aire a alta velocidad a través de las vías aéreas.

### 5.2 Parámetros Clínicos Evaluados
1. **FVC (Capacidad Vital Forzada):** El volumen máximo de aire exhalado con el máximo esfuerzo después de una inspiración máxima. Mide la capacidad volumétrica total de los pulmones. Un valor $<80\%$ del valor de referencia indica un **patrón restrictivo** (ej. fibrosis pulmonar, debilidad muscular respiratoria).
2. **FEV1 (Volumen Espiratorio Forzado en el primer segundo):** El volumen de aire expulsado durante el primer segundo de la maniobra de FVC. Depende directamente de la resistencia de las vías respiratorias.
3. **Relación FEV1/FVC (Índice de Tiffeneau):** Clínicamente, una relación menor al **$70\%$ (0.70)** es el criterio clave para diagnosticar un **patrón obstructivo** (ej. Asma, EPOC). En estas patologías, las vías respiratorias sufren de broncoconstricción o hipersecreción de moco, disminuyendo su radio interno. Según la ley de Poiseuille, la resistencia al flujo es inversamente proporcional a la cuarta potencia del radio ($R \propto 1/r^4$), por lo que una pequeña reducción del radio disminuye drásticamente el flujo de aire y por tanto el FEV1, disminuyendo la relación por debajo del 70%.

Este proyecto de ingeniería médica simula precisamente esta instrumentación de diagnóstico clínico al digitalizar y procesar la señal del soplido a través del acoplamiento Venturi-sensor, permitiendo comprender la íntima relación entre la mecánica toraco-pulmonar y las ecuaciones físicas de transporte de fluidos.
