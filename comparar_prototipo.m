% COMPARAR_PROTOTIPO  Alinea el prototipo QUBO de 8 qubits con el lado clasico.
%   Parte A: reproduce exactamente el prototipo (2 almacenes, 3 mercados) y lo resuelve
%            con QUBO (exhaustivo y, si existe, tabu) y con su gemelo MILP.
%   Parte B: misma QUBO construida desde una instancia con distancias; la decision de la QUBO
%            se evalua con rutas reales y se compara con el MILP completo del 2E-LRP.
clear; clc;

%% ===================== PARTE A: prototipo de 8 qubits =====================
I = generar_instancia(3, 2, 1);          % solo para la estructura; los datos se fijan abajo
I.f = [10; 18];
I.q = [1; 1; 1];  I.Q = [100; 100];
opc.W = [ 6 12 34 ;                      % w_jk del documento (filas = almacenes, cols = mercados)
         12 11 14 ];
opc.lambda1 = 50;  opc.lambda2 = 50;
U = construir_qubo_ubicacion(I, opc);
[h, J, off] = qubo_a_ising(U.Q, U.c, U.d);

fprintf('--- Prototipo: %d qubits ---\n', U.nq);
fprintf('Orden de qubits: %s\n', strjoin(U.nombres', ' '));
fprintf('h = %s\n', mat2str(h', 4));
[ii, mm] = find(J);
for t = 1:numel(ii), fprintf('J(q%d,q%d) = %.2f   ', ii(t) - 1, mm(t) - 1, J(ii(t), mm(t))); end
fprintf('\nOffset = %.2f   (el documento indica 210.5; el valor correcto es este)\n', off);

R = resolver_qubo(U, 'exhaustivo');
fprintf('\nEstado fundamental |q0..q7> = %s   energia = %.2f\n', sprintf('%d', R.q), R.energia);
fprintf('5 estados de menor energia:\n');
for t = 1:size(R.top, 1), fprintf('   %s   E = %.2f\n', sprintf('%d', R.top(t, 2:end)), R.top(t, 1)); end
fprintf('(Qiskit imprime q7..q0: el estado fundamental se veria como %s)\n', sprintf('%d', flipud(R.q)));

Mu = milp_ubicacion(I, U);
Su = resolver_milp(Mu);
fprintf('\nGemelo MILP: costo = %.2f, bits = %s  (%s)\n', Su.costo, sprintf('%d', Su.x), Su.solver);

if exist('qubo', 'file') == 2
    Rt = resolver_qubo(U, 'tabu');
    fprintf('Tabu (Quantum Computing support package): energia = %.2f, bits = %s\n', ...
            Rt.energia, sprintf('%d', Rt.q));
end

%% ===================== PARTE B: QUBO desde una instancia =====================
% Se prueban dos instancias pequenas para poder enumerar todos los estados de la QUBO
% (con mas qubits, usar resolver_qubo(U, 'tabu') en MATLAB).
casos = [5 2 7; 6 3 7];          % [clientes centros semilla]
for cs = 1:size(casos, 1)
    I = generar_instancia(casos(cs, 1), casos(cs, 2), casos(cs, 3));
    D = matriz_distancias(I);
    escala = max(I.f) + I.c2 * max(D(:)) + I.c1 * max(D(1, :)) * max(I.q);
    opcB.lambda1 = 2 * escala;  opcB.lambda2 = 2 * escala;  opcB.lambda3 = escala / max(I.q)^2;

    M = construir_milp(I);
    S = resolver_milp(M);
    sol = decodificar(I, M, S.x);
    [ok, cv] = verificar_solucion(I, sol);
    fprintf('\n--- Instancia %s ---\n', I.nombre);
    fprintf('MILP completo 2E-LRP: abre %s | costo %.2f (verificado: %d)\n', mat2str(sol.abiertos), cv, ok);

    for conCap = [false true]
        opcB.capacidad = conCap;
        Ic = I;
        Ic.Q = min(I.Q, I.NV * I.C2);       % capacidad efectiva: la del centro o la de su flota
        U = construir_qubo_ubicacion(Ic, opcB);
        if U.nq > 26
            fprintf('QUBO CON capacidad: %d qubits, demasiados para enumerar aqui (usar ''tabu'' en MATLAB)\n', U.nq);
            continue;
        end
        R = resolver_qubo(U, 'exhaustivo');
        y = R.q(U.iy);  X = R.q(U.ix);
        [Sq, solq] = evaluar_con_rutas(I, y, X);
        if conCap, txt = 'CON capacidad'; else, txt = 'SIN capacidad (como el prototipo)'; end
        fprintf('QUBO %s: %d qubits | abre %s | asigna %s\n', txt, U.nq, mat2str(find(y)'), mat2str((1:I.m) * X));
        if Sq.factible
            fprintf('   con rutas reales: costo %.2f | brecha frente al MILP completo %.2f %%\n', ...
                    Sq.costo_verificado, 100 * (Sq.costo_verificado - cv) / cv);
        else
            fprintf('   con rutas reales: INFACTIBLE (la flota o la capacidad del centro no alcanza)\n');
        end
    end
end
