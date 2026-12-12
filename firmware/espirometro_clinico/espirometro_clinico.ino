/*
  ==============================================================================
  Espirómetro Clínico - Versión Definitiva (Bioingeniería UdeA)
  Microcontrolador: ESP32-S3
  Hardware: 
   - OLED 128x32 (SDA=8, SCL=9)
   - Sensor DHT22 (Pin 5)
   - Sensor de Presión Diferencial MPXV7007DP (Pin 14)
   - LED RGB Neopixel Nativo (Pin 48)
  ==============================================================================
*/

#include "DHT.h"
#include <Wire.h>
#include <Adafruit_GFX.h>
#include <Adafruit_SSD1306.h>
#include <Adafruit_NeoPixel.h>

// ==========================================
// MODO DE TRABAJO (Comentar para usar hardware real)
// ==========================================
// #define SIMULAR_SENSOR 

// ==========================================
// CONFIGURACIÓN DE HARDWARE Y PINES
// ==========================================

// Pantalla OLED (SSD1306)
#define SCREEN_WIDTH 128
#define SCREEN_HEIGHT 32
#define OLED_RESET -1
Adafruit_SSD1306 display(SCREEN_WIDTH, SCREEN_HEIGHT, &Wire, OLED_RESET);

// LED RGB Nativo (NeoPixel de placa ESP32-S3 DevKitC-1)
#define RGB_PIN 48
#define NUMPIXELS 1
Adafruit_NeoPixel pixels(NUMPIXELS, RGB_PIN, NEO_GRB + NEO_KHZ800);

// Sensor DHT22 (Temperatura y Humedad)
#define DHTPIN 5
#define DHTTYPE DHT22
DHT dht(DHTPIN, DHTTYPE);

// Sensor de Presión Analógico (MPXV7007DP)
const int PRESSURE_PIN = 14;  
const float V_REF = 3.1;            // Voltaje de referencia real del ADC (S3 suele usar ~3.1V en escala completa)
const float ADC_RES = 4095.0;       // Resolución de 12 bits para ESP32-S3
const float DIVIDER_FACTOR = 0.6;   // Factor del divisor de tensión (R2 / (R1 + R2) = 15k / (10k + 15k) = 0.6)
const float SENSITIVITY = 0.286;    // Sensibilidad del sensor en V/kPa (de la hoja de datos: 286 mV/kPa)
float sensor_offset_real = 0.0;     // Voltaje de offset en reposo (calibrado en setup)

// ==========================================
// CONSTANTES FÍSICAS Y DE DISEÑO
// ==========================================
// Presión atmosférica local de Medellín (~1500 metros de altitud)
const float P_ATM_MEDELLIN = 85000.0; // En Pascales (85.0 kPa)

// Diámetros de diseño del Tubo Venturi 3D
const float D1 = 0.027; // Diámetro de entrada = 2.7 cm = 0.027 m
const float D2 = 0.017; // Diámetro de la garganta = 1.7 cm = 0.017 m
const float area_entrada = 3.141592 * sq(D1 / 2.0); // Área de entrada (5.725e-4 m^2)
const float area_garganta = 3.141592 * sq(D2 / 2.0); // Área de la garganta (2.269e-4 m^2)

// Constante geométrica de Bernoulli del tubo (relación de áreas)
// K = area_entrada / sqrt((area_entrada/area_garganta)^2 - 1)
const float BETA_FACTOR = sq(area_entrada / area_garganta) - 1.0; 
const float GEOMETRIC_CONST = area_entrada / sqrt(BETA_FACTOR); // ~ 0.000247 (Calculada)

// Coeficiente de descarga del tubo impreso en 3D (pérdidas por fricción y rugosidad)
const float C_D = 0.96; 

// Filtro Digital Paso Bajo en Software (EMA - Exponential Moving Average)
const float EMA_ALPHA = 0.2; // Coeficiente de suavizado (menor alpha = más filtrado)
float presionFiltrada = 0.0;

// Variables analíticas del flujo y volumen
float flujo_L_s = 0.0;
float volumen_Total_L = 0.0;
float volumen_BTPS_L = 0.0;

// Temporizadores de tareas
unsigned long tiempoAnteriorDHT = 0;
unsigned long tiempoAnteriorMuestreo = 0;
unsigned long tiempoUltimaExhalacion = 0;

// Valores iniciales de temperatura y humedad (por si falla el DHT22)
float tempActual = 25.0; 
float humActual = 60.0;
float air_density = 1.0; // Densidad del aire calculada dinámicamente (kg/m^3)
float btps_factor = 1.0; // Factor de corrección BTPS calculado dinámicamente

// ==========================================
// FUNCIONES ANALÍTICAS (FÍSICA MÉDICA)
// ==========================================

/*
  Calcula la densidad del aire húmedo (rho) en kg/m^3 usando la ecuación de estado
  del aire húmedo basándose en la temperatura y humedad medida por el DHT22.
*/
float calcularDensidadAire(float temp, float hum) {
  float T_kelvin = temp + 273.15;
  // Presión de saturación de vapor de agua en Pa (Fórmula de Tetens)
  float p_sat = 610.78 * pow(10, (7.5 * temp) / (temp + 237.3));
  // Presión parcial del vapor de agua
  float p_v = (hum / 100.0) * p_sat;
  // Presión parcial del aire seco
  float p_d = P_ATM_MEDELLIN - p_v;
  // Constantes específicas de gases
  const float Rd = 287.05;  // Constante del aire seco (J/kg*K)
  const float Rv = 461.495; // Constante del vapor de agua (J/kg*K)
  
  // Densidad del aire húmedo
  return (p_d / (Rd * T_kelvin)) + (p_v / (Rv * T_kelvin));
}

/*
  Calcula el factor de corrección BTPS (Body Temperature, Pressure, Saturated).
  Convierte el volumen de aire medido a temperatura ambiente (ATPS) al volumen real
  que ocuparía dentro de los pulmones a temperatura corporal (37°C) y saturado de vapor de agua.
*/
float calcularFactorBTPS(float temp, float hum) {
  float T_kelvin_amb = temp + 273.15;
  float T_kelvin_body = 310.15; // 37 °C + 273.15
  
  // Presión de saturación de vapor de agua a T ambiental
  float p_sat_amb = 610.78 * pow(10, (7.5 * temp) / (temp + 237.3));
  float p_v_amb = (hum / 100.0) * p_sat_amb;
  
  // Presión de saturación de vapor de agua a temperatura corporal (37 °C, es constante ~ 6.27 kPa)
  const float p_sat_body = 6270.0; // 6270 Pa = 47.07 mmHg
  
  // Ecuación general de corrección BTPS
  float factor = (T_kelvin_body / T_kelvin_amb) * ((P_ATM_MEDELLIN - p_v_amb) / (P_ATM_MEDELLIN - p_sat_body));
  return factor;
}

// ==========================================
// CONFIGURACIÓN INICIAL (SETUP)
// ==========================================
void setup() {
  Serial.begin(115200);
  
  // 1. Iniciar bus I2C en los pines físicos del encapsulado (SDA=8, SCL=9)
  Wire.begin(8, 9);

  // 2. Iniciar Pantalla OLED
  if(!display.begin(SSD1306_SWITCHCAPVCC, 0x3C)) {
    Serial.println(F("Error: No se detecta pantalla OLED SSD1306"));
    while(1); // Detener ejecución si no hay OLED
  }
  display.clearDisplay();
  display.setTextColor(SSD1306_WHITE);
  display.setTextSize(1);
  display.setCursor(0, 5);
  display.println("ESPIROMETRO CLINICO");
  display.setCursor(0, 18);
  display.println("Bioingenieria UdeA");
  display.display();

  // 3. Iniciar LED RGB (Azul durante la inicialización)
  pixels.begin();
  pixels.setPixelColor(0, pixels.Color(0, 0, 80)); 
  pixels.show();
  delay(1500);

  // 4. Configurar entradas analógicas del ESP32-S3
  analogReadResolution(12); // Establecer resolución a 12 bits (0-4095)
  dht.begin();
  
  // 5. Calibración en Cero (Tara) del sensor de presión
  // Lee y promedia el voltaje de salida para establecer la línea base sin flujo
  display.clearDisplay();
  display.setCursor(0, 5);
  display.println("CALIBRANDO SENSOR...");
  display.setCursor(0, 18);
  display.println("NO SOPLAR POR FAVOR");
  display.display();
  
  // LED Amarillo indicando calibración
  pixels.setPixelColor(0, pixels.Color(80, 80, 0)); 
  pixels.show();
  
  #ifndef SIMULAR_SENSOR
    delay(2000); // Dar tiempo al sensor para estabilizarse
    long sumCalibration = 0;
    const int numMuestras = 200;
    for (int i = 0; i < numMuestras; i++) {
      sumCalibration += analogRead(PRESSURE_PIN);
      delay(10); 
    }
    float avgCalADC = sumCalibration / (float)numMuestras;
    float vPinCal = (avgCalADC / ADC_RES) * V_REF;
    sensor_offset_real = vPinCal / DIVIDER_FACTOR; // Tensión real entregada por el sensor en reposo (~2.5V)
    
    Serial.print("Offset de Calibración Establecido (V): ");
    Serial.println(sensor_offset_real, 4);
  #else
    delay(2000);
    sensor_offset_real = 2.5000; // Offset ideal a la mitad de la alimentación de 5V
  #endif

  // Inicializar densidad de aire y BTPS por defecto
  air_density = calcularDensidadAire(tempActual, humActual);
  btps_factor = calcularFactorBTPS(tempActual, humActual);

  // Listo para medir (LED Verde)
  pixels.setPixelColor(0, pixels.Color(0, 60, 0)); 
  pixels.show();
  delay(1000);
  
  display.clearDisplay();
  display.display();
  
  tiempoAnteriorMuestreo = millis();
}

// ==========================================
// BUCLE PRINCIPAL (LOOP)
// ==========================================
void loop() {
  unsigned long tiempoActual = millis();

  // ====================================================
  // TAREA 1: LECTURA DHT22 (Cada 2 segundos - No Bloqueante)
  // ====================================================
  if (tiempoActual - tiempoAnteriorDHT >= 2000) {
    tiempoAnteriorDHT = tiempoActual;
    
    float h = dht.readHumidity();
    float t = dht.readTemperature();
    
    // Validar que la lectura no sea nula o corrupta
    if (!isnan(h) && !isnan(t)) {
      humActual = h;
      tempActual = t;
      // Recalcular densidad y factor de escala pulmonar en tiempo real
      air_density = calcularDensidadAire(tempActual, humActual);
      btps_factor = calcularFactorBTPS(tempActual, humActual);
    }
  }

  // ====================================================
  // TAREA 2: ADQUISICIÓN Y CÁLCULO FÍSICO (Cada 20ms = 50Hz)
  // ====================================================
  if (tiempoActual - tiempoAnteriorMuestreo >= 20) {
    float dt = (tiempoActual - tiempoAnteriorMuestreo) / 1000.0; // Intervalo de tiempo en segundos
    tiempoAnteriorMuestreo = tiempoActual;
    
    float pressure_cmH2O = 0.0;

    // A. Lectura u obtención del valor de presión
    #ifdef SIMULAR_SENSOR
      // Simula un patrón de exhalación humana (curva de espiración rápida y decaimiento)
      // Ciclo de soplido de 4 segundos
      float tiempoRelativo = (tiempoActual % 5000) / 1000.0;
      if (tiempoRelativo < 3.0) {
        // Simulación de curva de flujo espiratorio (Pico rápido y decaimiento exponencial)
        float soplido = 8.5 * tiempoRelativo * exp(-1.5 * tiempoRelativo);
        pressure_cmH2O = soplido * 4.5; // Escala a cmH2O
      } else {
        pressure_cmH2O = 0.0; // Reposo
      }
    #else
      // Lectura del hardware
      int rawADC = analogRead(PRESSURE_PIN);
      float vPin = (rawADC / ADC_RES) * V_REF; // Tensión medida en el pin
      float vSensor = vPin / DIVIDER_FACTOR;   // Reconstrucción de la tensión original de 5V del sensor
      
      // Calcular diferencia de tensión respecto a la tara calibrada
      float deltaV = vSensor - sensor_offset_real;
      
      // Zona muerta (Deadband) de 18 mV para descartar ruido eléctrico del ADC del ESP32-S3
      const float ZONA_MUERTA_V = 0.018; 
      float pressure_kPa = 0.0;
      if (abs(deltaV) > ZONA_MUERTA_V) {
        pressure_kPa = deltaV / SENSITIVITY;
      }
      
      pressure_cmH2O = pressure_kPa * 10.19716; // 1 kPa = 10.197 cmH2O
    #endif

    // B. Aplicar Filtro Digital EMA para suavizar ruidos del soplido
    presionFiltrada = (EMA_ALPHA * pressure_cmH2O) + ((1.0 - EMA_ALPHA) * presionFiltrada);

    // C. CÁLCULO DE CAUDAL (Bernoulli)
    flujo_L_s = 0.0;
    
    // Umbral de ruido mínimo para evitar falsas integraciones (aumentado a 0.15 cmH2O)
    if (presionFiltrada > 0.15) { 
      // Conversión de cmH2O a Pascales
      float presion_Pa = presionFiltrada * 98.0665; 
      
      // Aplicación de ecuación Venturi con densidad real recalculada por DHT22
      // Q = Cd * geometric_const * sqrt(2 * deltaP / rho)
      float caudal_m3_s = C_D * GEOMETRIC_CONST * sqrt((2.0 * presion_Pa) / air_density);
      flujo_L_s = caudal_m3_s * 1000.0; // Convertir m3/s a Litros/segundo
      
      // Integración numérica de volumen (Volumen = Flujo * deltaT)
      volumen_Total_L += flujo_L_s * dt;
      
      // Aplicar corrección BTPS en tiempo real
      volumen_BTPS_L = volumen_Total_L * btps_factor;
      
      tiempoUltimaExhalacion = tiempoActual;
      
      // Feedback visual del LED RGB: Naranja/Rojo según intensidad de exhalación
      int intensidad_rojo = map(flujo_L_s * 10, 0, 60, 50, 255);
      pixels.setPixelColor(0, pixels.Color(constrain(intensidad_rojo, 50, 255), 30, 0));
    } else {
      // Estado de reposo sin flujo: LED Verde tenue
      pixels.setPixelColor(0, pixels.Color(0, 15, 0));
      
      // Si pasan más de 3 segundos sin flujo, se reinicia el volumen para una nueva prueba
      if (tiempoActual - tiempoUltimaExhalacion > 3000 && volumen_Total_L > 0) {
        volumen_Total_L = 0.0;
        volumen_BTPS_L = 0.0;
      }
    }
    pixels.show();

    // ====================================================
    // TAREA 3: ACTUALIZACIÓN INTERFAZ OLED AESTHETIC
    // ====================================================
    // Pantalla optimizada con división física del espacio
    display.clearDisplay();
    
    // Dibujar línea divisora vertical
    display.drawFastVLine(82, 0, 32, SSD1306_WHITE);
    
    // Área Izquierda: Visualización de Volumen Pulmonar (BTPS)
    display.setCursor(0, 0);
    display.setTextSize(3); // Fuente grande y visible
    display.print(volumen_BTPS_L, 1);
    
    display.setTextSize(1);
    display.print(" L");
    
    display.setCursor(0, 24);
    display.print("VOLUMEN (BTPS)");
    
    // Área Derecha: Visualización de Sensores y Estado
    display.setCursor(86, 0);
    display.print("T:"); display.print(tempActual, 0); display.print(" C");
    
    display.setCursor(86, 11);
    display.print("H:"); display.print(humActual, 0); display.print(" %");
    
    display.setCursor(86, 22);
    // Mostrar flujo dinámico actual
    display.print("F:"); display.print(flujo_L_s, 1); 

    // Dibujar barra gráfica de flujo pequeña en el área derecha si hay flujo
    if (flujo_L_s > 0.1) {
      int bar_w = constrain(map(flujo_L_s * 10, 0, 60, 0, 18), 0, 18);
      display.drawRect(107, 24, 20, 5, SSD1306_WHITE);
      display.fillRect(108, 25, bar_w, 3, SSD1306_WHITE);
    }
    
    display.display();

    // ====================================================
    // TAREA 4: SALIDA SERIAL (Graficador y App Android)
    // ====================================================
    // Envía formato clave-valor csv para graficar en Arduino IDE o Bluetooth
    Serial.print("Flujo_L_s:");
    Serial.print(flujo_L_s, 3);
    Serial.print(",");
    Serial.print("Volumen_Raw_L:");
    Serial.print(volumen_Total_L, 3);
    Serial.print(",");
    Serial.print("Volumen_BTPS_L:");
    Serial.print(volumen_BTPS_L, 3);
    Serial.print(",");
    Serial.print("Presion_cmH2O:");
    Serial.println(presionFiltrada, 3);
    Serial.print(",");
    Serial.println(pressure_kPa);
  }
}
