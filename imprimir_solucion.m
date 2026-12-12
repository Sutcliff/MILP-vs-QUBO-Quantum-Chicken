function imprimir_solucion(I, sol)
% IMPRIMIR_SOLUCION  Muestra en texto los centros abiertos y las rutas.
fprintf('Centros abiertos: %s\n', mat2str(sol.abiertos));
for r = 1:numel(sol.rutas1)
    fprintf('  Camion %d: Planta -> %s -> Planta\n', r, ...
            strjoin(arrayfun(@(s) sprintf('C%d', s), sol.rutas1{r}, 'UniformOutput', false), ' -> '));
end
for s = 1:I.m
    for r = 1:numel(sol.rutas2{s})
        ruta = sol.rutas2{s}{r};
        txt = strjoin(arrayfun(@(c) sprintf('k%d', c), ruta, 'UniformOutput', false), ' -> ');
        if I.abierta2, fin = ''; else, fin = sprintf(' -> C%d', s); end
        fprintf('  Centro C%d, vehiculo %d (carga %g): C%d -> %s%s\n', ...
                s, r, sum(I.q(ruta)), s, txt, fin);
    end
end
end
