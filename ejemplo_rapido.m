% EJEMPLO_RAPIDO  Primera prueba: crea una instancia pequena, la resuelve y verifica.
% Ejecutar desde la carpeta del proyecto:  >> ejemplo_rapido

clear; clc;
I = generar_instancia(6, 3, 7);          % 6 clientes, 3 centros candidatos, semilla 7
M = construir_milp(I);
fprintf('Instancia %s: %d variables binarias, %d continuas, %d restricciones\n', ...
        I.nombre, M.n_bin, M.n_cont, M.n_restr);

S = resolver_milp(M, struct('solver', 'auto', 'tiempo_limite', 120));
fprintf('Solver: %s | estado: %s | costo: %.2f | tiempo: %.2f s\n', ...
        S.solver, S.estado, S.costo, S.tiempo);

if ~isempty(S.x)
    sol = decodificar(I, M, S.x);
    [ok, costo_v, fallas] = verificar_solucion(I, sol);
    fprintf('Verificacion independiente: %s | costo recalculado: %.2f\n', ...
            mat2str(ok), costo_v);
    if ~ok, fprintf('  - %s\n', fallas{:}); end
    imprimir_solucion(I, sol);
    graficar_solucion(I, sol);
end
