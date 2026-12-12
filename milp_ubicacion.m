function Mu = milp_ubicacion(I, U)
% MILP_UBICACION  Gemelo clasico EXACTO de la QUBO de ubicacion: mismas variables, mismo orden
% y mismo costo, pero con las restricciones como restricciones (sin penalizaciones).
%
%   min  sum_j f_j y_j + sum_jk w_jk x_jk
%   s.a. sum_j x_jk = 1            para cada mercado k
%        x_jk <= y_j
%        sum_k d_k x_jk <= Q_j y_j (solo si la QUBO incluye capacidad)
%
% Se resuelve con resolver_milp(Mu). El vector solucion tiene el mismo orden que los qubits
% (sin las holguras), asi que se compara bit a bit con la salida de la QUBO.

M = I.m;  N = I.n;  nv = M + M * N;
c = zeros(nv, 1);
c(U.iy) = I.f(:);
for j = 1:M, c(U.ix(j, :)) = U.W(j, :)'; end
rows = []; cols = []; vals = []; b = []; ct = '';
r = 0;
for k = 1:N
    r = r + 1;
    rows = [rows, r * ones(1, M)]; cols = [cols, U.ix(:, k)']; vals = [vals, ones(1, M)]; %#ok<AGROW>
    b(r, 1) = 1; ct(r) = 'S';
end
for j = 1:M
    for k = 1:N
        r = r + 1;
        rows = [rows, r, r]; cols = [cols, U.ix(j, k), U.iy(j)]; vals = [vals, 1, -1]; %#ok<AGROW>
        b(r, 1) = 0; ct(r) = 'U';
    end
end
if U.opc.capacidad
    for j = 1:M
        r = r + 1;
        rows = [rows, r * ones(1, N + 1)]; cols = [cols, U.ix(j, :), U.iy(j)]; %#ok<AGROW>
        vals = [vals, I.q(:)', -I.Q(j)]; b(r, 1) = 0; ct(r) = 'U'; %#ok<AGROW>
    end
end
Mu.A = sparse(rows, cols, vals, r, nv);
Mu.b = b;  Mu.ctype = ct(:);  Mu.c = c;
Mu.lb = zeros(nv, 1);  Mu.ub = ones(nv, 1);  Mu.vartype = repmat('I', nv, 1);
Mu.n_bin = nv;  Mu.n_cont = 0;  Mu.n_restr = r;
end
