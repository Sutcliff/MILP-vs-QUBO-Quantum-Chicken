from qiskit import QuantumCircuit, QuantumRegister, ClassicalRegister
from qiskit.quantum_info import Statevector
from qiskit.visualization import plot_histogram
from qiskit_aer import AerSimulator
from qiskit_aer.primitives import SamplerV2
import matplotlib.pyplot as plt
import numpy as np
from functools import reduce
import time

start_time = time.time()

# 2 almacenes, 3 mercados
I = np.array([1, 1])
Z = np.array([1, -1])

def term(ind_z, n_q=8):
  operadores = [Z if i in ind_z else I for i in range(n_q)]
  return reduce(np.kron, operadores)

E_t = (
    32.5 * term([0])
    + 28.5 * term([1])
    - 15.5 * term([2])
    - 18.5 * term([3])
    - 29.5 * term([4])
    - 18.5 * term([5])
    - 18.0 * term([6])
    - 19.5 * term([7])
    + 25.0 * (term([2, 5]) + term([3, 6]) + term([4, 7]))
    - 12.5 * (term([0, 2])
              + term([0, 3])
              + term([0, 4])
              + term([1, 5])
              + term([1, 6])
              + term([1, 7]))
    + 210.5
)

E_min = np.min(E_t)
idx_opt = np.argmin(E_t)
solucion = np.binary_repr(idx_opt, width=8)
t_diag = time.time() - start_time

print(f"Tiempo de diagnóstico:   {t_diag*1000:.3f} ms")

print(f"Energía mínima (E_min): {E_min}")
print(f"Índice óptimo (0-255):  {idx_opt}")
print(f"Vector |q0..q7>:        |{solucion}>")