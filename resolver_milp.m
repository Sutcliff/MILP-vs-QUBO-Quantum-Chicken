function S = resolver_milp(M, opc)
% RESOLVER_MILP  Resuelve el MILP armado por construir_milp con el solver disponible.
%
%   S = resolver_milp(M, opc)
%   opc.solver        'auto' (por defecto) | 'intlinprog' | 'glpk'
%                     'auto' usa intlinprog si existe (Optimization Toolbox); si no, glpk.
%   opc.tiempo_limite segundos (por defecto 300)
%   opc.brecha        brecha relativa de parada (por defecto 0 = optimo exacto)
%
%   Salida S: .x .costo .estado ('optimo' | 'factible' | 'sin_solucion' | 'error')
%             .tiempo (s, medido con tic/toc) .solver
%
%   Nota GLPKMEX: su campo extra.time se trunca a segundos enteros; por eso se usa tic/toc.

if nargin < 2, opc = struct(); end
if ~isfield(opc, 'solver'),        opc.solver = 'auto'; end
if ~isfield(opc, 'tiempo_limite'), opc.tiempo_limite = 300; end
if ~isfield(opc, 'brecha'),        opc.brecha = 0; end

es_octave = exist('OCTAVE_VERSION', 'builtin') > 0;
solver = lower(opc.solver);
if strcmp(solver, 'auto')
    if ~es_octave && exist('intlinprog', 'file') == 2
        solver = 'intlinprog';
    elseif exist('glpk', 'file') > 0
        solver = 'glpk';
    else
        error(['No hay solver MILP: instalar Optimization Toolbox (intlinprog) ', ...
               'o compilar GLPKMEX (MakeMexWindows.m / MakeMexLinux.m).']);
    end
end

S.solver = solver;  S.x = [];  S.costo = NaN;  S.estado = 'error';
t0 = tic;
switch solver
    case 'intlinprog'
        U = M.ctype == 'U';  L = M.ctype == 'L';  E = M.ctype == 'S';
        Ain = [M.A(U, :); -M.A(L, :)];   bin = [M.b(U); -M.b(L)];
        Aeq = M.A(E, :);                 beq = M.b(E);
        intcon = find(M.vartype == 'I');
        op = optimoptions('intlinprog', 'Display', 'off', ...
                          'MaxTime', opc.tiempo_limite, ...
                          'RelativeGapTolerance', max(opc.brecha, 1e-9));
        [x, fval, flag] = intlinprog(M.c, intcon, Ain, bin, Aeq, beq, M.lb, M.ub, op);
        if flag == 1
            S.estado = 'optimo';
        elseif flag == 2 || (flag == 0 && ~isempty(x))
            S.estado = 'factible';     % paro por tiempo con solucion
        else
            S.estado = 'sin_solucion';
        end
        if ~isempty(x), S.x = x; S.costo = fval; end

    case 'glpk'
        param.msglev = 0;
        param.mipgap = opc.brecha;
        if es_octave
            param.tmlim = round(1000 * opc.tiempo_limite);   % Octave: milisegundos
            [x, fval, errnum, extra] = glpk(M.c, M.A, M.b, M.lb, M.ub, M.ctype', ...
                                            M.vartype', 1, param);
            st = extra.status;
        else
            param.tmlim = opc.tiempo_limite;                  % GLPKMEX: segundos
            [x, fval, st] = glpk(M.c, M.A, M.b, M.lb, M.ub, M.ctype, M.vartype, 1, param);
        end
        % Codigos GLPK: 5 = optimo, 2 = factible (p.ej. limite de tiempo), otros = sin solucion
        if st == 5
            S.estado = 'optimo';
        elseif st == 2
            S.estado = 'factible';
        else
            S.estado = 'sin_solucion';
        end
        if any(st == [2 5]), S.x = x(:); S.costo = fval; end

    otherwise
        error('Solver no reconocido: %s', solver);
end
S.tiempo = toc(t0);
if ~isempty(S.x)
    S.x(M.vartype == 'I') = round(S.x(M.vartype == 'I'));   % limpiar 0.9999999 -> 1
end
end
