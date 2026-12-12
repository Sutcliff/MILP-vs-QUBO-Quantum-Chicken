function U = construir_qubo_ubicacion(I, opc)
% CONSTRUIR_QUBO_UBICACION  QUBO de apertura + asignacion (prototipo de 8 qubits), generalizado.
%
%   U = construir_qubo_ubicacion(I, opc)
%
% Mismas variables que el prototipo "Formulacion Matematica y Hamiltoniano de Ising (8 qubits)":
%   q = [ y_1 .. y_M ,  x_11 .. x_1N ,  x_21 .. x_2N , ... ,  x_M1 .. x_MN ]
%   y_j  = 1 si se abre el almacen/centro j          (= y(s) del MILP, con j = s)
%   x_jk = 1 si el mercado k se abastece desde j     (= z(c,s) del MILP, con k = c, j = s)
%   M = I.m (centros), N = I.n (mercados/clientes)  ->  Nqubits = M + M*N (+ holguras)
%
%   H(q) = sum_j f_j y_j + sum_jk w_jk x_jk
%          + lambda1 * sum_k (sum_j x_jk - 1)^2          (cada mercado, un solo almacen)
%          + lambda2 * sum_jk x_jk (1 - y_j)             (solo almacenes abiertos)
%          [+ lambda3 * sum_j (sum_k d_k x_jk + holgura_j - Q_j y_j)^2   si opc.capacidad]
%
%   w_jk = alpha2 * D_jk + alpha1 * D_0j * d_k   (reparto directo + troncal por unidad)
%   Por defecto alpha1 = I.c1 y alpha2 = I.c2; se pueden cambiar en opc.
%   Si opc.W (matriz M x N) existe, se usa directamente como w (p. ej. el prototipo).
%
% Salida (forma de MATLAB qubo(Q,c,d)):  H(q) = q'*U.Q*q + U.c'*q + U.d
%   U.Q simetrica con diagonal cero, U.nombres{i} = nombre de la variable del qubit i (base 0: q0 = U.nombres{1})
%   U.iy(j), U.ix(j,k): posicion (base 1) de cada variable en q.

if nargin < 2, opc = struct(); end
M = I.m;  N = I.n;
if ~isfield(opc, 'lambda1'),   opc.lambda1 = 50; end
if ~isfield(opc, 'lambda2'),   opc.lambda2 = 50; end
if ~isfield(opc, 'lambda3'),   opc.lambda3 = 50; end
if ~isfield(opc, 'capacidad'), opc.capacidad = false; end
if ~isfield(opc, 'alpha1'),    opc.alpha1 = I.c1; end
if ~isfield(opc, 'alpha2'),    opc.alpha2 = I.c2; end

% ---------- costos w_jk ----------
if isfield(opc, 'W') && ~isempty(opc.W)
    W = opc.W;
else
    D = matriz_distancias(I);
    W = zeros(M, N);
    for j = 1:M
        for k = 1:N
            W(j, k) = opc.alpha2 * D(1 + j, 1 + M + k) + opc.alpha1 * D(1, 1 + j) * I.q(k);
        end
    end
end

% ---------- indices (orden del prototipo) ----------
iy = (1:M)';
ix = zeros(M, N);
for j = 1:M, ix(j, :) = M + (j - 1) * N + (1:N); end
nq = M + M * N;
nombres = cell(nq, 1);
for j = 1:M, nombres{iy(j)} = sprintf('y%d', j); end
for j = 1:M, for k = 1:N, nombres{ix(j, k)} = sprintf('x%d%d', j, k); end, end

% holguras de capacidad (codificacion binaria)
ih = cell(M, 1);  coefh = cell(M, 1);
if opc.capacidad
    for j = 1:M
        Qj = I.Q(j);  nb = floor(log2(Qj)) + 1;
        coefh{j} = [2.^(0:nb - 2), Qj - (2^(nb - 1) - 1)];
        ih{j} = nq + (1:nb);
        for b = 1:nb, nombres{nq + b} = sprintf('s%d_%d', j, b); end
        nq = nq + nb;
    end
end

Qm = zeros(nq);  c = zeros(nq, 1);  d = 0;

% ---------- objetivo ----------
c(iy) = c(iy) + I.f(:);
for j = 1:M, c(ix(j, :)) = c(ix(j, :)) + W(j, :)'; end

% ---------- penalizaciones ----------
for k = 1:N    % lambda1 * (sum_j x_jk - 1)^2
    [Qm, c, d] = sumar_cuadrado(Qm, c, d, ix(:, k), ones(M, 1), -1, opc.lambda1);
end
for j = 1:M    % lambda2 * x_jk (1 - y_j)
    for k = 1:N
        c(ix(j, k)) = c(ix(j, k)) + opc.lambda2;
        Qm = sumar_producto(Qm, ix(j, k), iy(j), -opc.lambda2);
    end
end
if opc.capacidad   % lambda3 * (sum_k d_k x_jk + sum_b a_b s_jb - Q_j y_j)^2
    for j = 1:M
        vars = [ix(j, :)'; ih{j}(:); iy(j)];
        coef = [I.q(:); coefh{j}(:); -I.Q(j)];
        [Qm, c, d] = sumar_cuadrado(Qm, c, d, vars, coef, 0, opc.lambda3);
    end
end

U.Q = Qm;  U.c = c;  U.d = d;  U.W = W;  U.nombres = nombres;
U.iy = iy;  U.ix = ix;  U.ih = ih;  U.nq = nq;  U.opc = opc;
end

function [Q, c, d] = sumar_cuadrado(Q, c, d, vars, a, b0, lam)
% lam * (sum_i a_i q_i + b0)^2  con q_i binarias (q_i^2 = q_i)
for i = 1:numel(vars)
    c(vars(i)) = c(vars(i)) + lam * (a(i)^2 + 2 * a(i) * b0);
    for k = i + 1:numel(vars)
        Q = sumar_producto(Q, vars(i), vars(k), 2 * lam * a(i) * a(k));
    end
end
d = d + lam * b0^2;
end

function Q = sumar_producto(Q, i, k, val)
% agrega val * q_i * q_k repartido simetricamente
Q(i, k) = Q(i, k) + val / 2;
Q(k, i) = Q(k, i) + val / 2;
end
