function R = resolver_qubo(U, metodo)
% RESOLVER_QUBO  Minimiza H(q) = q'Qq + c'q + d.
%   metodo = 'exhaustivo' : prueba los 2^n estados (solo n <= 26). Da el estado fundamental exacto.
%            'tabu'       : MATLAB Support Package for Quantum Computing (qubo + solve), R2023a+.
%   R.q (vector 0/1), R.energia, R.metodo, R.tiempo
%   En exhaustivo tambien R.top: los 5 estados de menor energia [energia, bits...].
if nargin < 2, metodo = 'exhaustivo'; end
t0 = tic;
switch metodo
    case 'exhaustivo'
        n = U.nq;
        if n > 26, error('Demasiados qubits (%d) para enumerar; usar ''tabu''.', n); end
        E = zeros(2^n, 1);
        bloque = 2^min(n, 16);
        for v0 = 0:bloque:2^n - 1                     % por bloques (vectorizado)
            v = (v0:v0 + bloque - 1);
            B = zeros(n, bloque);
            for i = 1:n, B(i, :) = bitget(v, i); end
            E(v + 1) = sum(B .* (U.Q * B), 1)' + B' * U.c + U.d;
        end
        [Es, orden] = sort(E);
        R.q = double(bitget(orden(1) - 1, 1:n))';
        R.energia = Es(1);
        k = min(5, numel(Es));
        R.top = zeros(k, n + 1);
        for t = 1:k, R.top(t, :) = [Es(t), double(bitget(orden(t) - 1, 1:n))]; end
    case 'tabu'
        prob = qubo(U.Q, U.c, U.d);
        res = solve(prob);
        R.q = double(res.BestX(:));
        R.energia = res.BestFunctionValue;
    otherwise
        error('Metodo no reconocido: %s', metodo);
end
R.metodo = metodo;  R.tiempo = toc(t0);
end
