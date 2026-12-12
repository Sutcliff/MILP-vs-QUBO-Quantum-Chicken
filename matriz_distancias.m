function D = matriz_distancias(I)
% MATRIZ_DISTANCIAS  Distancias entre todos los nodos, en el orden [planta; centros; clientes].
%   Nodo 1 = planta, nodos 2..m+1 = centros, nodos m+2..m+n+1 = clientes.
%   Si I.D trae una matriz (por ejemplo, distancias reales por carretera), se usa tal cual.

N = 1 + I.m + I.n;
if isfield(I, 'D') && ~isempty(I.D)
    D = I.D;
    if any(size(D) ~= [N N])
        error('I.D debe ser de %dx%d (planta, centros, clientes).', N, N);
    end
    return;
end

P = [I.planta; I.sat; I.cli];
D = zeros(N);
for a = 1:N
    for b = 1:N
        if strcmpi(I.coord_tipo, 'latlon')
            D(a, b) = haversine_km(P(a, :), P(b, :));
        else
            D(a, b) = sqrt(sum((P(a, :) - P(b, :)).^2));
        end
    end
end
end

function d = haversine_km(p1, p2)
% Distancia en linea recta sobre la Tierra (km). Para rutas reales conviene
% multiplicar por un factor de tortuosidad (~1.3) o cargar I.D desde un servicio de mapas.
R = 6371;
la1 = p1(1) * pi / 180;  lo1 = p1(2) * pi / 180;
la2 = p2(1) * pi / 180;  lo2 = p2(2) * pi / 180;
h = sin((la2 - la1) / 2)^2 + cos(la1) * cos(la2) * sin((lo2 - lo1) / 2)^2;
d = 2 * R * asin(min(1, sqrt(h)));
end
