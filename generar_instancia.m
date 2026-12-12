function I = generar_instancia(n, m, semilla)
% GENERAR_INSTANCIA  Crea una instancia sintetica del 2E-LRP (planta -> centros de acopio -> clientes).
%
%   I = generar_instancia(n, m, semilla)
%     n       : numero de clientes (puntos de venta / mercados)
%     m       : numero de centros de acopio candidatos (satelites)
%     semilla : entero para que la instancia sea reproducible
%
%   Unidades sugeridas: coordenadas en km, demanda en jabas (o kg), costos en soles.
%   Todos los valores son de ejemplo; reemplazarlos por datos reales con leer_instancia_csv.

if nargin < 3, semilla = 1; end
% Generador propio (congruencial lineal): da EXACTAMENTE los mismos numeros en MATLAB
% y en Octave, de modo que una semilla define la misma instancia en cualquier equipo.
estado = mod(semilla * 2654435761 + 12345, 2^32);
    function u = rnd(r, c)
        u = zeros(r, c);
        for kk = 1:r*c
            estado = mod(1664525 * estado + 1013904223, 2^32);
            u(kk) = estado / 2^32;
        end
    end

I.nombre  = sprintf('sint_n%d_m%d_s%d', n, m, semilla);
I.n = n;
I.m = m;

% --- Ubicaciones (km) ---
I.planta = [0 0];                         % planta de beneficio / granja principal
I.sat    = 20 + 60 * rnd(m, 2);          % centros de acopio candidatos
I.cli    = 10 + 80 * rnd(n, 2);          % clientes
I.coord_tipo = 'xy';                      % 'xy' (km) o 'latlon' (grados)

% --- Demandas y capacidades ---
I.q  = 1 + floor(10 * rnd(n, 1));        % demanda de cada cliente (jabas)
tot  = sum(I.q);
I.Q  = ceil(1.2 * tot / max(1, m - 1)) * ones(m, 1);   % capacidad de cada centro
I.f  = 300 + 200 * rnd(m, 1);            % costo fijo de abrir/operar cada centro

% --- Flota 1er escalon (propia, rutas cerradas planta -> centros -> planta) ---
I.C1 = tot;            % capacidad de cada camion grande
I.K1 = 2;              % camiones disponibles
I.F1 = 150;            % costo fijo por camion usado
I.c1 = 3.0;            % costo por km

% --- Flota 2do escalon (tercerizada, rutas abiertas centro -> clientes) ---
I.C2 = max(I.q) + ceil(0.35 * tot / max(1, m));   % capacidad de cada vehiculo pequeno
I.NV = 3;              % vehiculos maximos por centro
I.F2 = 60;             % costo fijo por vehiculo usado
I.c2 = 1.5;            % costo por km
I.abierta2 = true;     % true: el vehiculo no vuelve al centro (flota tercerizada)

I.D = [];              % matriz de distancias opcional; vacia => se calcula de coordenadas
end
