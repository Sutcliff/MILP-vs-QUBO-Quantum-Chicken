function M = construir_milp(I)
% CONSTRUIR_MILP  Arma el MILP del 2E-LRP en forma matricial:
%
%     min c'x   s.a.  A(i,:)*x  [<= | = | >=]  b(i)   segun ctype(i) = 'U' | 'S' | 'L'
%                     lb <= x <= ub,   vartype(j) = 'C' (continua) | 'I' (entera)
%
%   Esta forma la aceptan directamente glpk (GLPKMEX en MATLAB, o glpk de Octave)
%   y, mediante resolver_milp, tambien intlinprog.
%
% MODELO (un solo objetivo: costo; datos deterministas). Basado en Hajghani et al. (2023),
% sin los objetivos de CO2/social ni la parte difusa:
%   - 1er escalon: camiones propios, rutas CERRADAS planta -> centros abiertos -> planta.
%   - 2do escalon: vehiculos (tercerizados), rutas ABIERTAS centro -> clientes
%                  (o cerradas si I.abierta2 = false).
%   - Cada cliente se atiende una vez desde un unico centro; capacidades de centros y vehiculos.
%   - Subrutas eliminadas con flujo de carga (single-commodity flow).
%
% VARIABLES (en este orden):
%   y(s)        1 si se abre el centro s                                  [binaria]
%   z(c,s)      1 si el cliente c se asigna al centro s                   [binaria]
%   v(k)        arco k del 1er escalon usado (nodos: 0 = planta, 1..m)    [binaria]
%   g(k)        carga del camion en el arco k del 1er escalon             [continua]
%   x(s,k)      arco k de la red del centro s usado (0 = centro, 1..n)    [binaria]
%   f(s,k)      carga del vehiculo en el arco k de la red del centro s    [continua]

n = I.n;  m = I.m;
D = matriz_distancias(I);
q = I.q(:);  Qtot = sum(q);

% ---------- listas de arcos ----------
A1 = zeros(0, 2);                       % 1er escalon: nodos 0..m
for a = 0:m
    for b = 0:m
        if a ~= b, A1(end+1, :) = [a b]; end %#ok<AGROW>
    end
end
A2 = zeros(0, 2);                       % 2do escalon (misma lista para cada centro): nodos 0..n
for i = 0:n
    for j = 0:n
        if i == j, continue; end
        if I.abierta2 && j == 0, continue; end   % ruta abierta: no se regresa al centro
        A2(end+1, :) = [i j]; %#ok<AGROW>
    end
end
nA1 = size(A1, 1);  nA2 = size(A2, 1);

% ---------- indices ----------
iy = (1:m)';
iz = reshape(m + (1:n*m), n, m);                 % iz(c,s)
iv = (m + n*m + (1:nA1))';
ig = iv(end) + (1:nA1)';
ix = reshape(ig(end) + (1:m*nA2), nA2, m);       % ix(k,s)
iF = reshape(ix(end) + (1:m*nA2), nA2, m);       % iF(k,s)
nvar = iF(end);

% ---------- objetivo ----------
c = zeros(nvar, 1);
c(iy) = I.f(:);
d1 = zeros(nA1, 1);
for k = 1:nA1, d1(k) = D(1 + A1(k,1), 1 + A1(k,2)); end
c(iv) = I.c1 * d1;
salePlanta = find(A1(:,1) == 0);
c(iv(salePlanta)) = c(iv(salePlanta)) + I.F1;        % costo fijo por camion usado
for s = 1:m
    d2 = zeros(nA2, 1);
    for k = 1:nA2
        d2(k) = D(nodo2(A2(k,1), s, m), nodo2(A2(k,2), s, m));
    end
    c(ix(:, s)) = I.c2 * d2;
    saleCentro = find(A2(:,1) == 0);
    c(ix(saleCentro, s)) = c(ix(saleCentro, s)) + I.F2; % costo fijo por vehiculo usado
end

% ---------- cotas y tipos ----------
lb = zeros(nvar, 1);
ub = ones(nvar, 1);
vartype = repmat('I', nvar, 1);          % 'I' con ub = 1 equivale a binaria
ub(ig) = I.C1;   vartype(ig) = 'C';
ub(ig(A1(:,2) == 0)) = 0;                % el camion vuelve vacio a la planta
for s = 1:m
    ub(iF(:, s)) = I.C2;  vartype(iF(:, s)) = 'C';
    if ~I.abierta2
        ub(iF(A2(:,2) == 0, s)) = 0;     % ruta cerrada: el vehiculo vuelve vacio
    end
end

% ---------- restricciones ----------
R = {}; V = {}; b = []; ct = '';
    function fila(cols, vals, rhs, tipo)
        R{end+1} = cols(:)'; V{end+1} = vals(:)'; b(end+1, 1) = rhs; ct(end+1) = tipo;
    end
% (Las funciones anidadas son validas en MATLAB y en Octave >= 6.)

% (1) cada cliente asignado a exactamente un centro
for cc = 1:n, fila(iz(cc, :), ones(1, m), 1, 'S'); end

for s = 1:m
    % (2) asignacion solo a centros abiertos  y  (3) capacidad del centro
    for cc = 1:n, fila([iz(cc, s) iy(s)], [1 -1], 0, 'U'); end
    fila([iz(:, s); iy(s)], [q; -I.Q(s)], 0, 'U');
    for cc = 1:n
        in_k  = find(A2(:,2) == cc);  out_k = find(A2(:,1) == cc);
        % (4) entra un vehiculo a cada cliente asignado
        fila([ix(in_k, s); iz(cc, s)], [ones(numel(in_k),1); -1], 0, 'S');
        % (5) sale a lo mas uno (abierta) / exactamente uno (cerrada)
        if I.abierta2, t = 'U'; else, t = 'S'; end
        fila([ix(out_k, s); iz(cc, s)], [ones(numel(out_k),1); -1], 0, t);
        % (6) balance de carga: lo que entra - lo que sale = demanda del cliente
        fila([iF(in_k, s); iF(out_k, s); iz(cc, s)], ...
             [ones(numel(in_k),1); -ones(numel(out_k),1); -q(cc)], 0, 'S');
    end
    sal = find(A2(:,1) == 0);
    % (7) vehiculos que salen del centro <= NV * y
    fila([ix(sal, s); iy(s)], [ones(numel(sal),1); -I.NV], 0, 'U');
    if ~I.abierta2
        ent = find(A2(:,2) == 0);
        fila([ix(ent, s); ix(sal, s)], [ones(numel(ent),1); -ones(numel(sal),1)], 0, 'S');
    end
    % (8) la carga que sale del centro = demanda asignada
    fila([iF(sal, s); iz(:, s)], [ones(numel(sal),1); -q], 0, 'S');
    % (9) cotas de carga en cada arco i->j usado (desigualdades validas que ajustan el modelo):
    %     q_j * x <= f <= (C2 - q_i) * x    (q = 0 para el centro)
    %     y el arco solo une clientes asignados a ese centro: x <= z(i,s), x <= z(j,s)
    for k = 1:nA2
        i = A2(k, 1);  j = A2(k, 2);
        qi = 0; if i > 0, qi = q(i); end
        qj = 0; if j > 0, qj = q(j); end
        fila([iF(k, s) ix(k, s)], [1 -(I.C2 - qi)], 0, 'U');
        if qj > 0, fila([iF(k, s) ix(k, s)], [-1 qj], 0, 'U'); end
        if i > 0, fila([ix(k, s) iz(i, s)], [1 -1], 0, 'U'); end
        if j > 0, fila([ix(k, s) iz(j, s)], [1 -1], 0, 'U'); end
    end
end

% 1er escalon
for s = 1:m
    in_k = find(A1(:,2) == s);  out_k = find(A1(:,1) == s);
    % (10) un camion entra y sale de cada centro abierto
    fila([iv(in_k); iy(s)],  [ones(numel(in_k),1); -1], 0, 'S');
    fila([iv(out_k); iy(s)], [ones(numel(out_k),1); -1], 0, 'S');
    % (11) balance de carga del camion: entrega en s = demanda asignada a s
    fila([ig(in_k); ig(out_k); iz(:, s)], ...
         [ones(numel(in_k),1); -ones(numel(out_k),1); -q], 0, 'S');
end
salP = find(A1(:,1) == 0);  entP = find(A1(:,2) == 0);
fila([iv(salP); iv(entP)], [ones(numel(salP),1); -ones(numel(entP),1)], 0, 'S');  % (12)
fila(iv(salP), ones(numel(salP),1), I.K1, 'U');                                    % (13) flota
fila(ig(salP), ones(numel(salP),1), Qtot, 'S');                                    % (14) sale todo
for k = 1:nA1, fila([ig(k) iv(k)], [1 -I.C1], 0, 'U'); end                         % (15)

% ---------- ensamblar matriz dispersa ----------
nr = numel(b);
lens = cellfun(@numel, R);
rows = repelem(1:nr, lens);
cols = [R{:}];
vals = [V{:}];
M.A = sparse(rows, cols, vals, nr, nvar);
M.b = b;  M.ctype = ct(:);  M.c = c;  M.lb = lb;  M.ub = ub;  M.vartype = vartype;
M.idx = struct('y', iy, 'z', iz, 'v', iv, 'g', ig, 'x', ix, 'f', iF);
M.A1 = A1;  M.A2 = A2;  M.D = D;
M.n_bin = sum(vartype == 'I');  M.n_cont = sum(vartype == 'C');  M.n_restr = nr;
end

function k = nodo2(i, s, m)
% Nodo local del 2do escalon (0 = centro s, c = cliente c) -> indice global en D.
if i == 0, k = 1 + s; else, k = 1 + m + i; end
end
