function I = leer_instancia_csv(archivo_nodos, archivo_flota, archivo_dist)
% LEER_INSTANCIA_CSV  Carga una instancia real desde archivos CSV (separador coma).
%
%   I = leer_instancia_csv('nodos.csv', 'flota.csv')
%   I = leer_instancia_csv('nodos.csv', 'flota.csv', 'distancias.csv')
%
% nodos.csv  (una fila por nodo, con encabezado):
%   tipo,id,x,y,demanda,capacidad,costo_fijo
%   tipo = planta | centro | cliente     (exactamente una planta)
%   x,y  = km, o latitud,longitud si flota.csv trae coord_tipo = latlon
%   demanda solo para clientes; capacidad y costo_fijo solo para centros (en los demas, 0)
%
% flota.csv  (clave,valor):
%   C1,K1,F1,c1  camiones del 1er escalon (capacidad, cantidad, costo fijo, costo por km)
%   C2,NV,F2,c2  vehiculos del 2do escalon (capacidad, max por centro, costo fijo, costo por km)
%   abierta2     1 = rutas abiertas (flota tercerizada), 0 = cerradas
%   coord_tipo   0 = xy en km, 1 = latlon
%
% distancias.csv (opcional): matriz cuadrada sin encabezado, en el orden
%   [planta; centros en el orden del archivo; clientes en el orden del archivo].
%   Recomendado con datos reales: distancias por carretera, no en linea recta.

fid = fopen(archivo_nodos, 'r');
if fid < 0, error('No se pudo abrir %s', archivo_nodos); end
fgetl(fid);                                           % encabezado
C = textscan(fid, '%s %s %f %f %f %f %f', 'Delimiter', ',');
fclose(fid);
tipo = lower(strtrim(C{1}));
X = [C{3} C{4}];  dem = C{5};  cap = C{6};  cf = C{7};

ip = find(strcmp(tipo, 'planta'));
is = find(strcmp(tipo, 'centro'));
ic = find(strcmp(tipo, 'cliente'));
if numel(ip) ~= 1, error('Debe haber exactamente una planta.'); end

I.nombre = archivo_nodos;
I.n = numel(ic);  I.m = numel(is);
I.planta = X(ip, :);  I.sat = X(is, :);  I.cli = X(ic, :);
I.q = dem(ic);  I.Q = cap(is);  I.f = cf(is);
I.ids_centros = C{2}(is);  I.ids_clientes = C{2}(ic);

fid = fopen(archivo_flota, 'r');
if fid < 0, error('No se pudo abrir %s', archivo_flota); end
F = textscan(fid, '%s %f', 'Delimiter', ',');
fclose(fid);
p = struct();
for k = 1:numel(F{1}), p.(strtrim(F{1}{k})) = F{2}(k); end
campos = {'C1', 'K1', 'F1', 'c1', 'C2', 'NV', 'F2', 'c2'};
for k = 1:numel(campos)
    if ~isfield(p, campos{k}), error('Falta %s en %s', campos{k}, archivo_flota); end
    I.(campos{k}) = p.(campos{k});
end
I.abierta2 = true;   if isfield(p, 'abierta2'),   I.abierta2 = p.abierta2 ~= 0; end
I.coord_tipo = 'xy'; if isfield(p, 'coord_tipo') && p.coord_tipo == 1, I.coord_tipo = 'latlon'; end

I.D = [];
if nargin >= 3 && ~isempty(archivo_dist)
    I.D = dlmread(archivo_dist, ',');
end

if any(I.q > I.C2), warning('Hay clientes con demanda mayor que la capacidad de un vehiculo.'); end
if sum(I.q) > sum(I.Q), warning('La demanda total supera la capacidad de todos los centros.'); end
end
