function [h, J, offset] = qubo_a_ising(Q, c, d)
% QUBO_A_ISING  Convierte H(q) = q'Qq + c'q + d (Q simetrica, diagonal cero) a Ising:
%   H(Z) = sum_i h_i Z_i + sum_{i<m} J_im Z_i Z_m + offset,   con q_i = (1 - Z_i)/2
% (misma convencion que el prototipo: bit 0 <-> Z = +1, bit 1 <-> Z = -1).
%   h      : vector de campos locales
%   J      : matriz triangular superior de acoplamientos
%   offset : termino constante
if any(abs(diag(Q)) > 0)
    c = c + diag(Q);  Q = Q - diag(diag(Q));
end
Q = (Q + Q') / 2;
h = -c / 2 - sum(Q, 2) / 2;
J = triu(Q, 1) / 2;
offset = d + sum(c) / 2 + sum(sum(triu(Q, 1))) / 2;
end
