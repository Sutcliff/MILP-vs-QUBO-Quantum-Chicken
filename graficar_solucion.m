function graficar_solucion(I, sol, archivo)
% GRAFICAR_SOLUCION  Dibuja planta, centros, clientes y rutas de ambos escalones.
%   graficar_solucion(I, sol)            -> abre una figura
%   graficar_solucion(I, sol, 'r.png')   -> ademas guarda la imagen
figure; hold on; box on; axis equal;
P = I.planta;  S = I.sat;  K = I.cli;
% 1er escalon (camiones)
for r = 1:numel(sol.rutas1)
    pts = [P; S(sol.rutas1{r}, :); P];
    plot(pts(:,1), pts(:,2), '-', 'LineWidth', 2.5, 'Color', [0.2 0.2 0.2]);
end
% 2do escalon (vehiculos)
col = lines(max(I.m, 1));
for s = 1:I.m
    for r = 1:numel(sol.rutas2{s})
        pts = [S(s, :); K(sol.rutas2{s}{r}, :)];
        if ~I.abierta2, pts = [pts; S(s, :)]; end
        plot(pts(:,1), pts(:,2), '-', 'LineWidth', 1.2, 'Color', col(s, :));
    end
end
plot(P(1), P(2), 'ks', 'MarkerSize', 12, 'MarkerFaceColor', 'k');
abiertos = false(I.m, 1);  abiertos(sol.abiertos) = true;
plot(S(abiertos, 1), S(abiertos, 2), '^', 'MarkerSize', 11, 'MarkerFaceColor', [0.85 0.33 0.1], 'Color', 'k');
plot(S(~abiertos, 1), S(~abiertos, 2), '^', 'MarkerSize', 11, 'Color', [0.6 0.6 0.6]);
plot(K(:,1), K(:,2), 'o', 'MarkerSize', 6, 'MarkerFaceColor', 'w', 'Color', 'k');
for c = 1:I.n, text(K(c,1) + 1, K(c,2) + 1, sprintf('k%d', c), 'FontSize', 8); end
for s = 1:I.m, text(S(s,1) + 1, S(s,2) - 2, sprintf('C%d', s), 'FontSize', 9, 'FontWeight', 'bold'); end
title(sprintf('%s  (cuadro = planta, triangulo = centro, circulo = cliente)', I.nombre), 'Interpreter', 'none');
hold off;
if nargin >= 3 && ~isempty(archivo), print(gcf, archivo, '-dpng', '-r120'); end
end
