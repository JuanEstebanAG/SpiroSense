// ==============================================================================
// ESPIRÓMETRO PARAMÉTRICO - PIEZA 3: TAPA DE LA CARCASA
// Universidad de Antioquia - Laboratorio de Sensores (Práctica 9)
// ==============================================================================

$fn = 64;

// ==========================================
// PARÁMETROS DE DISEÑO (Deben coincidir con la Base)
// ==========================================
wall_thick = 2.0;           // Grosor de pared de la caja (mm)
clearance = 0.4;            // Tolerancia de impresión (mm)

// Dimensiones de la caja
box_w = 52.0;               // Ancho externo de la caja (mm)
box_l = 110.0;              // Largo externo de la caja (mm)

// Parámetros de la Tapa
cover_thick = 2.5;          // Espesor de la tapa (mm)
lip_h = 2.0;                // Altura del labio de encaje (mm)

// Medidas de la Pantalla OLED 0.96"
oled_pcb_w = 27.3;          // Ancho PCB de la pantalla (mm)
oled_pcb_l = 27.3;          // Largo PCB de la pantalla (mm)
oled_screen_w = 22.0;       // Ancho de la ventana activa de visualización (mm)
oled_screen_l = 11.5;       // Alto de la ventana activa de visualización (mm)

// Coordenadas locales para centrar la OLED (Y de 0 a 110)
y_oled = 55.0;              // Centrada a la mitad del largo

// ==========================================
// GENERACIÓN DE LA GEOMETRÍA 3D
// ==========================================
difference() {
    union() {
        // 1. Tapa plana superior
        translate([-box_w/2, 0, 0])
            cube([box_w, box_l, cover_thick]);
            
        // 2. Labio (Lip) interno de centrado y encaje
        // Evita que la tapa se deslice o baile lateralmente sobre la base
        translate([-box_w/2 + wall_thick + clearance, wall_thick + clearance, -lip_h])
            cube([box_w - 2*(wall_thick + clearance), box_l - 2*(wall_thick + clearance), lip_h]);
    }
    
    // 3. SUBTRACCIONES (Perforaciones y Detalles)
    
    // Ventana pasante para la pantalla OLED (Ver la pantalla desde afuera)
    translate([0, y_oled, cover_thick/2])
        cube([oled_screen_w, oled_screen_l, cover_thick + lip_h + 2], center=true);
        
    // Rebaje/Bolsillo interno para alojar el módulo PCB de la pantalla OLED
    // Permite que la pantalla encaje plana por detrás de la tapa
    translate([0, y_oled, -lip_h - 0.1])
        cube([oled_pcb_w + 2*clearance, oled_pcb_l + 2*clearance, lip_h + 0.8], center=true);
        
    // Ranuras de ventilación sobre el procesador ESP32-S3 (enfriamiento pasivo)
    // Ubicadas a la derecha de la pantalla (X positivo) y hacia arriba (Y de 75 a 95)
    for (i = [-3 : 3]) {
        translate([12, y_oled + 25 + i*3.5, cover_thick/2])
            cube([12, 1.6, cover_thick + 2], center=true);
    }
    
    // 4 Agujeros de cierre M2 en las esquinas (pasan los tornillos hacia la base)
    // Diámetro de 2.2mm
    translate([-box_w/2 + 4, 4, -lip_h - 1])
        cylinder(r=1.1, h=10);
    translate([box_w/2 - 4, 4, -lip_h - 1])
        cylinder(r=1.1, h=10);
    translate([-box_w/2 + 4, box_l - 4, -lip_h - 1])
        cylinder(r=1.1, h=10);
    translate([box_w/2 - 4, box_l - 4, -lip_h - 1])
        cylinder(r=1.1, h=10);
        
    // Avellanados superiores para ocultar las cabezas de los tornillos M2
    translate([-box_w/2 + 4, 4, cover_thick - 1.2])
        cylinder(r=2.1, h=2.0);
    translate([box_w/2 - 4, 4, cover_thick - 1.2])
        cylinder(r=2.1, h=2.0);
    translate([-box_w/2 + 4, box_l - 4, cover_thick - 1.2])
        cylinder(r=2.1, h=2.0);
    translate([box_w/2 - 4, box_l - 4, cover_thick - 1.2])
        cylinder(r=2.1, h=2.0);
        
 // Texto de identificación grabado (Espirómetro UdeA)
translate([-20, 24, cover_thick - 0.8])
    linear_extrude(height = 1)
        text("ESPIRÓMETRO", size = 4.0, font = "Liberation Sans:style=Bold");

translate([-6, 16, cover_thick - 0.8])
    linear_extrude(height = 1)
        text("UdeA", size = 4.0, font = "Liberation Sans:style=Bold");

translate([-22, 8, cover_thick - 0.8])   // ajusta Y según diseño
    linear_extrude(height = 1)
        text("Clínica San Juan", size = 4.0, font = "Liberation Sans:style=Bold");

}
