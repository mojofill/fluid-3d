# The Physics of the Atmosphere
How do you simulate fluids? How do clouds form? How does smoke rise? We will attempt to answer these questions and simulate these effects.
## Navier Stokes Equations
It all starts with the equations below:

Momentum equation:
$$\rho(\frac{\partial u}{\partial t}+(u\cdot \nabla)u)=-\nabla p +\nu \nabla^2u+f$$

Conservation equation:
$$\nabla \cdot u=0$$

Let us break down the equations and its terms.

$\rho=$ density of the fluid. If we model the fluid as an incompressible fluid, then the density is *constant*. For now, we are only simulating an incompressible fluid, thus the density is constant. Note that this is different from the smoke density, which is variable with respect to time.

$u$ is the velocity field. More specifically, $u$ is a variable dependent on four variables. $u(x,y,z,t)$ is a vector field that takes in for input a position $(x,y,z)$ and time $t$. $\frac{\partial u}{\partial t}$ is the partial derivative of $u$ with respect to $t$. This means at a specific point $\bar x=(x,y,z)$, $\frac{\partial u}{\partial t}$ describes the rate of change of the velocity at $\bar x$ with respect to time $t$.

$(u\cdot \nabla)u$ is the advection term. Recall that $\nabla$, pronounced "del", is the vector differential operator. Namely, $\nabla = (\frac{\partial}{\partial x}, \frac{\partial}{\partial y}, \frac{\partial}{\partial z})$ in $\mathbb{R}^3$. We can define $u\cdot\nabla=u_x\frac{\partial}{\partial x}+u_y\frac{\partial}{\partial y}+u_z\frac{\partial}{\partial z}$. This is called a **single scalar differential operator**. Notice that applying this operator to a field preserves its type. Let $r$ be a scalar field (such as density or temperature). Applying the scalar operator: $(u\cdot \nabla)r=u_x\frac{\partial r}{\partial x}+u_y\frac{\partial r}{\partial y}+u_z\frac{\partial r}{\partial z}$. Since $\frac{\partial r}{\partial x_i}$ is a scalar, the whole expression is a scalar.

Applying this to a velocity field such as $u$ is a bit different. Since $(u\cdot \nabla)$ is a scalar operator, applying it to a vector simply distributes the operator across each scalar component individually. Let's examine $(u\cdot \nabla)u$. We have:

$$(u\cdot \nabla)u=\begin{bmatrix}
(u\cdot \nabla)u_x\\
(u\cdot \nabla)u_y\\
(u\cdot \nabla)u_z
\end{bmatrix}
=\begin{bmatrix}
u_x\frac{\partial u_x}{\partial x}+u_y\frac{\partial u_x}{\partial y}+u_z\frac{\partial u_x}{\partial z}\\
u_x\frac{\partial u_y}{\partial x}+u_y\frac{\partial u_y}{\partial y}+u_z\frac{\partial u_y}{\partial z}\\
u_x\frac{\partial u_z}{\partial x}+u_y\frac{\partial u_z}{\partial y}+u_z\frac{\partial u_z}{\partial z}
\end{bmatrix}
$$

Thus, $(u\cdot \nabla)u$ yields another vector field. But what is it?

This term is called the advection term. Intuitively, it tells us how the velocity changes from the velocity field itself. In this (current) simulation, the advection term is never computed (discretized). Instead, the actual advection itself is simulated.

The semi-Lagrangian advection technique asks *Where did the data at this particular location come from?* The answer is at $x_{previous}=x-u(x,t)\Delta t$. Thus, semi Lagrangian advection does $$q(x,t+\Delta t)=q(x-u(x,t)\Delta t, t)$$
for all points $x$, where $q$ is any field, such as $u$ (velocity field), $p_s$ (smoke density), or $T$ (temperature).

Finally, note that because we are simulating an incompressible fluid, $\frac{Du}{Dt}=0$, where $\frac{Du}{Dt}=\frac{\partial u}{\partial t}+(u\cdot \nabla)u$ is called the material derivative. $\frac{Du}{Dt}=0\implies \frac{\partial u}{\partial t}=-(u\cdot \nabla)u$. Thus, in order to update the simulation at $u(x,y,z,t_i)$ to $u(x,y,z,t_{i+1})$, all we need to do is perform advection.

That is entirety of the left hand side. Now, let us approach the right hand side.

Recall that $\frac{Du}{Dt}=0$. Thus, the left hand side is also equal to $0$. The left hand side can be thought of as $F_{net}$, and since the fluid is in equillibrium, that requires $F_{net}=0$, which is exactly what we have. 

The first term on the left hand side is $-\nabla p$. This is the negative gradient of pressure, $p$. Intuitively this makes sense - fluids experience a force from areas of high pressure to low pressure, which is exactly $-\nabla p$.

The second term is the viscosity term, $\nu\nabla^2u$. $\nu$ is the viscosity coefficient, determines how strong the viscosity force is. The more interesting part is $\nabla^2u$, which is called the Laplacian. This is the "divergence of the gradient" of $u$. More concretely, $\nabla^2u=\nabla\cdot(\nabla u)$. One question that rises is: how do we discretize this term?

For a regular gradient, this is simple enough. Consider a scalar field $q$. To discretize $\nabla q$, we can do:

$$\nabla q=\begin{pmatrix}
\frac{\partial q}{\partial x}\\
\frac{\partial q}{\partial y}\\
\frac{\partial q}{\partial z}
\end{pmatrix}\approx\begin{pmatrix}
\frac{q_{i+1,j,k}-q_{i,j,k}}{h}\\
\frac{q_{i,j+1,k}-q_{i,j,k}}{h}\\
\frac{q_{i,j,k+1}-q_{i,j,k}}{h}
\end{pmatrix}$$

Similarly, for the divergence $\nabla\cdot q$, we can do:

$$\nabla\cdot q=
\frac{\partial q}{\partial x}
+\frac{\partial q}{\partial y}
+\frac{\partial q}{\partial z}\approx
\frac{q_{i+1,j,k}-q_{i,j,k}}{h}+
\frac{q_{i,j+1,k}-q_{i,j,k}}{h}+
\frac{q_{i,j,k+1}-q_{i,j,k}}{h}
$$

For the Laplacian, we must do:

$$\nabla^2 q=\nabla\cdot(\nabla q)=\nabla \cdot \begin{pmatrix}
\frac{\partial q}{\partial x}\\
\frac{\partial q}{\partial y}\\
\frac{\partial q}{\partial z}
\end{pmatrix}=
\frac{\partial^2q}{\partial x^2}+
\frac{\partial^2q}{\partial y^2}+
\frac{\partial^2q}{\partial z^2}
$$

WLOG, we can discretize 

$$\frac{\partial^2q}{\partial x^2}\approx\frac{\frac{\partial q_{i+1,j,k}}{\partial x}-\frac{\partial q_{i,j,k}}{\partial x}}{h}\approx\frac{\frac{q_{i+1,j,k}-q_{i,j,k}}{h}-\frac{q_{i,j,k}-q_{i-1,j,k}}{h}}{h}=\frac{q_{i+1,j,k}+q_{i-1,j,k}-2q_{i,j,k}}{h^2}$$

Thus, in total, we have $$\nabla^2 q\approx \frac{\sum_{x\in\{all\space6\space neighbors\}}p_x-6q_{i,j,k}}{h^2}$$

The third and final term on the left hand side is the external force, $f$, which can be gravity, among other things.

Finally, the conservation equation $\nabla\cdot u=0$ tells us that the divergence of any point in the simulation is 0. That is, at any point in the field, the amount of fluid entering is equal to the amount leaving.

Now that we've described every term in the Navier Stokes equation, we need to define our simulation. The core of the simulation is the pressure solver. The simulation takes in any velocity field $u$, and adjusts the field in such a way that the resulting pressure force corrects the velocity field $u$ to obey both the momentum and the conservation equation. 

Firstly, before we define the steps to the simulation, we must describe the staggered grid.

## Staggered Grid
Let $w,l,h$ be the width, length, and height of our grid. That is, let $G$ be our grid, where **dims**($G$) = $(w,l,h)$. Scalar fields such as $p_s$ or $T$ have the same dimensions as the grid. On the other hand, the velocity field is different. Instead of storing velocities per cell, velocities are stored per face. Since each face has its own unique velocity value, there must be three grids for each component. Thus, let us define $U_x$, $U_y$, and $U_z$ to be our three grids. For every component $i$, there is an extra full face for that grid. That is, **dims**($U_x$) = $(w+1,l,h)$, **dims**($U_y$) = $(w,l+1,h)$, and **dims**($U_z$) = $(w,l,h+1)$.

A key reason we use a staggered grid is to efficiently compute the divergence of a cell. Without a staggered grid, where each cell has velocity that has full three dimensional freedom to point wherever, it becomes a lot harder to compute the divergence, among other quantities that rely on the velocity. 

One might ask, how do we find the velocity at any particular cell $(i,j,k)$, then? We simply trilinearly interpolate the velocity components at $U_x$, $U_y$, and $U_z$, respectively. For example, $u_x(\bar x,t)=f(U_x,\bar x+\frac{1,0.5,0.5}{\textbf{dims}(U_x)})$, where $f$ is the trilinear interpolation function. Division by **dims**($U_x$) is to normalize the coordinate from grid space to normalized field space. As for the peculiar $(1,0.5,0.5)$, that comes from adding $(0.5,0.5,0.5)$ to move from the top left corner of the cell to the cell center (in field space!), and the final $(0.5,0,0)$ it added for the $+1$ in the $x$ dimension of $U_x$.

For an intuitive explanation, imagine a $1\times 1\times 1$ cube, $C$. Here, $U_x$ has dimensions $2\times 1\times 1$, as there are two faces. Set a $1\times 1\times 1$ cube with on left face of $C$, and another $1\times 1\times 1$ cube on the right face of $C$, where both faces split their respective cubes down the middle. We have now created $U_x$, being the two cubes. Now, it is clear that to reach the middle of $C$ starting from the top left corner of $U_x$, we have to add $1$ for $x$, but only $0.5$ for $y$ and $z$.

<figure>
  <img src="src/assets/images/staggered_grid.png" alt="Alt text description" width=600>
</figure>

$p=$ *original point in grid space,* $p'=$ *translated point in grid space, and* $\frac{p'}{\textbf{dims}(U_x)}=$ *point in normalized field space (not shown in diagram!)*

The remaining components $u_y$ and $u_z$ follow the same computations.

## Simulation Pseudocode
The pseudocode for the simulation can be compressed as such:

```
Fluid Simulation:
    1. Apply external* forces (gravity, etc. *can also apply viscosity and diffusion)
    2. Advect velocities (can use semi-Lagrangian, MacCormack, etc)
    3. Solve for pressure (Red-Black Gauss-Seidel)
    4. Apply pressure force
    5. Advect scalars (smoke, temperature, humidity, etc)
```

This is the entire simulation for one time step $\Delta t$. 