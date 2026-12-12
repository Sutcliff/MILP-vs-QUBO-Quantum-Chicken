% EJECUTAR_BENCHMARK  Resuelve una bateria de instancias y guarda los resultados en CSV.
% Esta es la tabla de referencia clasica contra la que luego se compara QUBO.
%   >> ejecutar_benchmark
% Editar la seccion CONFIGURACION segun el tiempo disponible.

clear; clc;

% ===================== CONFIGURACION =====================
tamanos       = [5 2; 8 3; 10 3; 12 4; 15 4];   % [clientes centros]
semillas      = 1:3;
solver        = 'auto';          % 'auto' | 'intlinprog' | 'glpk'
tiempo_limite = 300;             % segundos por instancia
archivo_csv   = 'resultados_milp.csv';
% =========================================================

fid = fopen(archivo_csv, 'w');
fprintf(fid, 'instancia,n,m,solver,estado,costo_solver,costo_verificado,factible,tiempo_s,n_bin,n_cont,n_restr\n');
for t = 1:size(tamanos, 1)
    for sem = semillas
        I = generar_instancia(tamanos(t, 1), tamanos(t, 2), sem);
        M = construir_milp(I);
        S = resolver_milp(M, struct('solver', solver, 'tiempo_limite', tiempo_limite));
        ok = 0; cv = NaN;
        if ~isempty(S.x)
            sol = decodificar(I, M, S.x);
            [ok, cv] = verificar_solucion(I, sol);
        end
        fprintf(fid, '%s,%d,%d,%s,%s,%.4f,%.4f,%d,%.3f,%d,%d,%d\n', I.nombre, I.n, I.m, ...
                S.solver, S.estado, S.costo, cv, ok, S.tiempo, M.n_bin, M.n_cont, M.n_restr);
        fprintf('%-18s %-10s %-12s costo=%10.2f  verificado=%d  t=%7.2f s\n', ...
                I.nombre, S.solver, S.estado, S.costo, ok, S.tiempo);
    end
end
fclose(fid);
fprintf('\nResultados guardados en %s\n', archivo_csv);
