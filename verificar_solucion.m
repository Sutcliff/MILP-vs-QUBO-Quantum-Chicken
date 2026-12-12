function [ok, costo, fallas] = verificar_solucion(I, sol)
% VERIFICAR_SOLUCION  Revisa una solucion SIN usar el MILP y recalcula su costo.
%
%   [ok, costo, fallas] = verificar_solucion(I, sol)
%   Sirve para juzgar con el mismo criterio cualquier metodo: MILP, metaheuristica o QUBO.
%   sol debe tener: abiertos, rutas2{s} (rutas de clientes), rutas1 (rutas de centros).

D = matriz_distancias(I);
n = I.n;  m = I.m;
fallas = {};
P = @(s) 1 + s;          % indice del centro s en D
C = @(c) 1 + m + c;      % indice del cliente c en D

costo = sum(I.f(sol.abiertos));
visto = zeros(n, 1);
carga = zeros(m, 1);

% --- 2do escalon ---
for s = 1:m
    rutas = sol.rutas2{s};
    if isempty(rutas), continue; end
    if ~any(sol.abiertos == s)
        fallas{end+1} = sprintf('El centro %d tiene rutas pero no esta abierto.', s); %#ok<AGROW>
    end
    if numel(rutas) > I.NV
        fallas{end+1} = sprintf('El centro %d usa %d vehiculos (max %d).', s, numel(rutas), I.NV); %#ok<AGROW>
    end
    for r = 1:numel(rutas)
        ruta = rutas{r};
        if isempty(ruta), continue; end
        visto(ruta) = visto(ruta) + 1;
        cr = sum(I.q(ruta));
        carga(s) = carga(s) + cr;
        if cr > I.C2 + 1e-9
            fallas{end+1} = sprintf('Ruta %d del centro %d lleva %g (cap. %g).', r, s, cr, I.C2); %#ok<AGROW>
        end
        dist = D(P(s), C(ruta(1)));
        for k = 2:numel(ruta), dist = dist + D(C(ruta(k-1)), C(ruta(k))); end
        if ~I.abierta2, dist = dist + D(C(ruta(end)), P(s)); end
        costo = costo + I.F2 + I.c2 * dist;
    end
    if carga(s) > I.Q(s) + 1e-9
        fallas{end+1} = sprintf('El centro %d recibe %g (cap. %g).', s, carga(s), I.Q(s)); %#ok<AGROW>
    end
end
if any(visto ~= 1)
    fallas{end+1} = sprintf('Clientes no atendidos exactamente una vez: %s', mat2str(find(visto ~= 1)')); %#ok<AGROW>
end

% --- 1er escalon ---
if numel(sol.rutas1) > I.K1
    fallas{end+1} = sprintf('Se usan %d camiones (max %d).', numel(sol.rutas1), I.K1); %#ok<AGROW>
end
visitas = zeros(m, 1);
for r = 1:numel(sol.rutas1)
    ruta = sol.rutas1{r};
    visitas(ruta) = visitas(ruta) + 1;
    cr = sum(carga(ruta));
    if cr > I.C1 + 1e-9
        fallas{end+1} = sprintf('Camion %d lleva %g (cap. %g).', r, cr, I.C1); %#ok<AGROW>
    end
    dist = D(1, P(ruta(1)));
    for k = 2:numel(ruta), dist = dist + D(P(ruta(k-1)), P(ruta(k))); end
    dist = dist + D(P(ruta(end)), 1);
    costo = costo + I.F1 + I.c1 * dist;
end
abiertos = false(m, 1);  abiertos(sol.abiertos) = true;
if any(visitas(abiertos) ~= 1)
    fallas{end+1} = 'Algun centro abierto no es visitado exactamente una vez por un camion.'; %#ok<AGROW>
end
if any(visitas(~abiertos) > 0)
    fallas{end+1} = 'Un camion visita un centro cerrado.'; %#ok<AGROW>
end

ok = isempty(fallas);
end
