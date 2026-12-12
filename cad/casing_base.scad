// ==============================================================================
// ESPIRÓMETRO PARAMÉTRICO - PIEZA 2: BASE DE LA CARCASA
// Universidad de Antioquia - Laboratorio de Sensores (Práctica 9)
// ==============================================================================

$fn = 64;

// ==========================================
// PARÁMETROS DE DISEÑO (Deben coincidir con Tubo Venturi)
// ==========================================
wall_thick = 2.0;           // Grosor de pared de la caja (mm)
clearance = 0.4;            // Tolerancia de impresión (holgura) (mm)

// Dimensiones de la caja
box_w = 52.0;               // Ancho externo de la caja (mm)
box_l = 110.0;              // Largo externo de la caja (mm)
box_h = 26.0;               // Alto externo de la caja (mm)

// Ubicaciones de los elementos (en sistema local: Y de 0 a 110)
// Calculados como: Z_global - 5.0 (ya que la plataforma empieza en Z=5)
y_tap1 = 5.0;               // Centro de toma de presión P1 (10.0 - 5.0)
y_tap2 = 40.73;             // Centro de toma de presión P2 (45.73 - 5.0)
y_dht = 88.04;              // Centro de ventana DHT22 (93.04 - 5.0)

// Medidas de componentes para calces
esp_w = 25.5;               // Ancho ESP32-S3 DevKit
esp_l = 63.0;               // Largo ESP32-S3 DevKit
press_w = 12.1;             // Ancho sensor MPXV7007DP
press_l = 12.1;             // Largo sensor MPXV7007DP
dht_w = 15.1;               // Ancho DHT22
dht_l = 25.0;               // Largo DHT22

// ==========================================
// GENERACIÓN DE LA GEOMETRÍA 3D
// ==========================================
difference() {
    union() {
        // 1. Cuerpo principal externo de la caja
        difference() {
            translate([-box_w/2, 0, 0])
                cube([box_w, box_l, box_h]);
            
            // Vaciado interno
            translate([-box_w/2 + wall_thick, wall_thick, wall_thick])
                cube([box_w - 2*wall_thick, box_l - 2*wall_thick, box_h + 2]);
        }
        
        // 2. SOPORTES INTERNOS (Adiciones)
        
        // Rieles/Soportes de descanso para la PCB del ESP32-S3
        // Elevan la placa 4mm del suelo para evitar cortocircuitos
        // Colocados al lado derecho (X de 0 a 24)
        translate([5, 40, wall_thick]) {
            cube([4, 4, 4]); // Esquina trasera izquierda
            translate([esp_w + 2*clearance - 4, 0, 0]) cube([4, 4, 4]); // Esquina trasera derecha
            translate([0, esp_l - 4, 0]) cube([4, 4, 4]); // Esquina delantera izquierda
            translate([esp_w + 2*clearance - 4, esp_l - 4, 0]) cube([4, 4, 4]); // Esquina delantera derecha
        }
        
        // Compartimento (Paredes) para asegurar el sensor MPXV7007DP
        // Ubicado al lado izquierdo (X negativo) alineado con los Taps
        translate([-box_w/2 + wall_thick + 2, y_tap1 - press_l/2 - clearance - 1, wall_thick]) {
            difference() {
                cube([press_w + 4, press_l + 2*clearance + 2, 8]);
                translate([2, 1, -0.1])
                    cube([press_w + 2*clearance, press_l + 2*clearance, 9]);
            }
        }
        
        // Compartimento (Paredes) para asegurar el DHT22
        // Lo sostiene verticalmente sobre la ventana del fondo
        translate([-dht_w/2 - clearance - 2, y_dht - dht_l/2 - clearance - 2, wall_thick]) {
            difference() {
                cube([dht_w + 2*clearance + 4, dht_l + 2*clearance + 4, 8]);
                translate([2, 2, -0.1])
                    cube([dht_w + 2*clearance, dht_l + 2*clearance, 9]);
            }
        }
    }
    
    // 3. SUBTRACCIONES Y PERFORACIONES (Huecos)
    
    // Agujero de paso para la Toma P1 (Venturi)
    translate([0, y_tap1, -1])
        cylinder(r=1.9, h=wall_thick + 2); // 3.8mm de diámetro (pasa el tap rígido de 3.3mm)
        
    // Agujero de paso para la Toma P2 (Venturi)
    translate([0, y_tap2, -1])
        cylinder(r=1.9, h=wall_thick + 2);
        
    // Ventana en el fondo para la cara sensora del DHT22
    translate([-dht_w/2 - clearance, y_dht - dht_l/2 - clearance, -1])
        cube([dht_w + 2*clearance, dht_l + 2*clearance, wall_thick + 2]);
        
    // Ranura de paso para el cable USB UART a PC (Alimentación/Programación del ESP32-S3)
    // Centrada en la pared delantera (Y = 110)
    translate([5 + esp_w/2 - 6, box_l - wall_thick - 1, wall_thick + 4])
        cube([12, wall_thick + 2, 8]);
        
    // Agujeros de paso de tornillos M3 hacia la plataforma del tubo Venturi (4 esquinas)
    translate([-15, 7, -1])
        cylinder(r=1.7, h=wall_thick + 2);
    translate([15, 7, -1])
        cylinder(r=1.7, h=wall_thick + 2);
    translate([-15, 103, -1])
        cylinder(r=1.7, h=wall_thick + 2);
    translate([15, 103, -1])
        cylinder(r=1.7, h=wall_thick + 2);
        
    // Avellanados internos para cabezas de tornillos M3 (Para que queden al ras)
    translate([-15, 7, 1.2])
        cylinder(r=3.1, h=wall_thick);
    translate([15, 7, 1.2])
        cylinder(r=3.1, h=wall_thick);
    translate([-15, 103, 1.2])
        cylinder(r=3.1, h=wall_thick);
    translate([15, 103, 1.2])
        cylinder(r=3.1, h=wall_thick);
        
    // Orificios roscables M2 en las esquinas superiores para cerrar la Tapa
    // Diámetro de 1.6mm (para tornillos M2)
    translate([-box_w/2 + 4, 4, box_h - 8])
        cylinder(r=0.8, h=10);
    translate([box_w/2 - 4, 4, box_h - 8])
        cylinder(r=0.8, h=10);
    translate([-box_w/2 + 4, box_l - 4, box_h - 8])
        cylinder(r=0.8, h=10);
    translate([box_w/2 - 4, box_l - 4, box_h - 8])
        cylinder(r=0.8, h=10);
}
