function [S, sol] = evaluar_con_rutas(I, y, X, opc)
% EVALUAR_CON_RUTAS  Costo REAL del 2E-LRP para una decision de apertura/asignacion dada.
%
%   [S, sol] = evaluar_con_rutas(I, y, X)
%   y : vector M x 1 (centros abiertos), X : matriz M x N (X(j,k) = 1 si el mercado k va al centro j)
%       -> tal como salen de la QUBO de ubicacion (U.iy, U.ix).
%   Fija y y la asignacion en el MILP completo (construir_milp) y deja que optimice SOLO las rutas.
%   Asi la decision de la QUBO y la del MILP completo se miden con la misma vara: costo total
%   con rutas reales, verificado por verificar_solucion.

if nargin < 4, opc = struct(); end
M = construir_milp(I);
M.lb(M.idx.y) = y(:);  M.ub(M.idx.y) = y(:);
Z = X';                                   % construir_milp usa z(c,s); la QUBO usa x(s,c)
M.lb(M.idx.z(:)) = Z(:);  M.ub(M.idx.z(:)) = Z(:);
S = resolver_milp(M, opc);
sol = [];
if ~isempty(S.x)
    sol = decodificar(I, M, S.x);
    [S.factible, S.costo_verificado] = verificar_solucion(I, sol);
else
    S.factible = false;  S.costo_verificado = NaN;   % p. ej. la asignacion viola capacidades
end
end
