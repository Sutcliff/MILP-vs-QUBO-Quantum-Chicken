function sol = decodificar(I, M, x)
% DECODIFICAR  Convierte el vector x del MILP (o de cualquier otro metodo) en rutas legibles.
%
%   sol.abiertos : centros abiertos
%   sol.asig     : sol.asig(c) = centro que atiende al cliente c (0 si ninguno)
%   sol.rutas2   : sol.rutas2{s} = celda de rutas; cada ruta es el orden de clientes
%   sol.rutas1   : celda de rutas de camiones; cada ruta es el orden de centros
%
%   Rutas de un solo arco por nodo: si x tuviera errores (arcos sobrantes, ciclos),
%   la reconstruccion se detiene y verificar_solucion lo detectara.

n = I.n;  m = I.m;
y = round(x(M.idx.y));
sol.abiertos = find(y > 0.5)';
sol.asig = zeros(n, 1);
for cc = 1:n
    s = find(round(x(M.idx.z(cc, :))) > 0.5, 1);
    if ~isempty(s), sol.asig(cc) = s; end
end

% --- 2do escalon ---
sol.rutas2 = cell(m, 1);
for s = 1:m
    usados = M.A2(round(x(M.idx.x(:, s))) > 0.5, :);
    rutas = {};
    inicios = usados(usados(:,1) == 0, 2);
    for r = 1:numel(inicios)
        ruta = inicios(r);
        actual = inicios(r);
        for paso = 1:n
            sig = usados(usados(:,1) == actual, 2);
            if isempty(sig) || sig(1) == 0, break; end
            ruta(end+1) = sig(1); %#ok<AGROW>
            actual = sig(1);
        end
        rutas{end+1} = ruta; %#ok<AGROW>
    end
    sol.rutas2{s} = rutas;
end

% --- 1er escalon ---
usados = M.A1(round(x(M.idx.v)) > 0.5, :);
sol.rutas1 = {};
inicios = usados(usados(:,1) == 0, 2);
for r = 1:numel(inicios)
    ruta = inicios(r);
    actual = inicios(r);
    for paso = 1:m
        sig = usados(usados(:,1) == actual, 2);
        if isempty(sig) || sig(1) == 0, break; end
        ruta(end+1) = sig(1); %#ok<AGROW>
        actual = sig(1);
    end
    sol.rutas1{end+1} = ruta;
end
end
