// ==============================================================================
// ESPIRÓMETRO PARAMÉTRICO - PIEZA 1: TUBO VENTURI
// Universidad de Antioquia - Laboratorio de Sensores (Práctica 9)
// ==============================================================================

$fn = 100; // Calidad del renderizado

// ==========================================
// PARÁMETROS GEOMÉTRICOS DEL TUBO
// ==========================================
venturi_d1 = 26.0;         // Diámetro interno de entrada/salida (mm)
venturi_d2 = 12.0;         // Diámetro interno de la garganta (mm)
venturi_l_inlet = 20.0;     // Longitud sección de entrada (mm)
venturi_l_outlet = 20.0;    // Longitud sección de salida (mm)
venturi_l_throat = 15.0;    // Longitud de la garganta (mm)
venturi_conv_angle = 21.0;  // Ángulo convergente (grados)
venturi_div_angle = 8.0;    // Ángulo divergente (grados)
venturi_wall = 3.0;         // Espesor de pared del tubo (mm)

// ==========================================
// PARÁMETROS DE TOMAS Y ACOPLAMIENTO
// ==========================================
tap_od = 3.3;               // Diámetro exterior de tomas de presión (mm)
tap_id = 1.6;               // Diámetro interior de tomas de presión (mm)
tap_height = 8.0;           // Altura de protuberancia del tap sobre la plataforma (mm)
dht_w = 15.1;               // Ancho sensor DHT22 (mm)
dht_h = 7.7;                // Espesor sensor DHT22 (mm)

// ==========================================
// CÁLCULOS GEOMÉTRICOS INTERNOS
// ==========================================
r1 = venturi_d1 / 2;
r2 = venturi_d2 / 2;
l_conv = (r1 - r2) / tan(venturi_conv_angle); // ~18.23mm
l_div = (r1 - r2) / tan(venturi_div_angle);   // ~49.81mm
total_length = venturi_l_inlet + l_conv + venturi_l_throat + l_div + venturi_l_outlet; // ~123.04mm

// Ubicaciones axiales (eje Z)
z_tap1 = venturi_l_inlet / 2;
z_tap2 = venturi_l_inlet + l_conv + venturi_l_throat / 2;
z_dht = total_length - venturi_l_outlet - 10; // Cerca de la salida, antes del tramo final

// Distancia externa desde el centro del tubo al plano de montaje
platform_x = r1 + venturi_wall; // 13.0 + 3.0 = 16.0mm

// ==========================================
// GENERACIÓN DE LA GEOMETRÍA 3D
// ==========================================
difference() {
    union() {
        // 1. Cuerpo principal del tubo Venturi (extruido por rotación)
        rotate_extrude() {
            polygon(points=[
                [0, 0],
                [r1 + venturi_wall, 0],
                [r1 + venturi_wall, venturi_l_inlet],
                [r2 + venturi_wall, venturi_l_inlet + l_conv],
                [r2 + venturi_wall, venturi_l_inlet + l_conv + venturi_l_throat],
                [r1 + venturi_wall, venturi_l_inlet + l_conv + venturi_l_throat + l_div],
                [r1 + venturi_wall, total_length],
                [0, total_length]
            ]);
        }
        
        // 2. Plataforma de montaje plana (bloque sólido que se intersecta con el tubo)
        // Crea una cara plana en X = platform_x para que apoye la base de la caja
        translate([0, -20, 5])
            cube([platform_x, 40, 110]);
            
        // 3. Válvulas/Tomas de presión (prolongaciones cilíndricas sobre la plataforma)
        // Toma P1 (Entrada)
        translate([0, 0, z_tap1])
            rotate([0, 90, 0])
                cylinder(r=tap_od/2, h=platform_x + tap_height);
                
        // Toma P2 (Garganta)
        translate([0, 0, z_tap2])
            rotate([0, 90, 0])
                cylinder(r=tap_od/2, h=platform_x + tap_height);
    }
    
    // 4. SUBTRACCIÓN DEL CANAL INTERNO (AIRE)
    rotate_extrude() {
        polygon(points=[
            [0, -1],
            [r1, -1],
            [r1, venturi_l_inlet],
            [r2, venturi_l_inlet + l_conv],
            [r2, venturi_l_inlet + l_conv + venturi_l_throat],
            [r1, venturi_l_inlet + l_conv + venturi_l_throat + l_div],
            [r1, total_length + 1],
            [0, total_length + 1]
        ]);
    }
    
    // 5. CONDUCTOS DE LAS TOMAS DE PRESIÓN (Paso total hacia el diámetro interno)
    // Conducto P1 (Entrada)
    translate([-1, 0, z_tap1])
        rotate([0, 90, 0])
            cylinder(r=tap_id/2, h=platform_x + tap_height + 3);
            
    // Conducto P2 (Garganta)
    translate([-1, 0, z_tap2])
        rotate([0, 90, 0])
            cylinder(r=tap_id/2, h=platform_x + tap_height + 3);
            
    // 6. VENTANA PARA EL SENSOR DHT22 (Humedad/Temperatura)
    // Atraviesa la plataforma plana y la pared del tubo hasta el canal de aire
    translate([-1, -dht_w/2, z_dht - dht_h/2])
        cube([platform_x + 2, dht_w, dht_h]);
        
    // 7. AGUJEROS ROSCABLES PARA MONTAJE DE LA CAJA (4 esquinas de la plataforma)
    // Diámetro de 2.6mm (para roscar tornillos M3 directamente en el plástico)
    translate([platform_x - 5, -15, 12])
        rotate([0, 90, 0])
            cylinder(r=1.3, h=10);
            
    translate([platform_x - 5, 15, 12])
        rotate([0, 90, 0])
            cylinder(r=1.3, h=10);
            
    translate([platform_x - 5, -15, 108])
        rotate([0, 90, 0])
            cylinder(r=1.3, h=10);
            
    translate([platform_x - 5, 15, 108])
        rotate([0, 90, 0])
            cylinder(r=1.3, h=10);
}
