%% MINIMAL FLUID SOLVER - Comprehensive Documented Version
% =========================================================================
% A complete 2D fluid simulation with extensive documentation.
% Implements Jos Stam's "Stable Fluids" algorithm (SIGGRAPH 1999).
%
% This version includes:
%   - Detailed comments for EVERY line of code
%   - Meaningful variable names throughout
%   - Mathematical explanations in function headers
%   - Finite number of frames (not infinite loop)
%
% HOW TO RUN:
%   Press F5 (Run) in MATLAB. Simulation runs for 300 frames then stops.
%
% NO TOOLBOXES REQUIRED
%
% =========================================================================
% PHYSICAL BACKGROUND:
%
% We simulate INCOMPRESSIBLE FLUID FLOW governed by the Navier-Stokes eqns:
%
%   Momentum:        ∂u/∂t + (u·∇)u = -(1/ρ)∇p + ν∇²u + f
%   Incompressibility: ∇·u = 0
%
% Where:
%   u = velocity vector field [m/s]
%   ρ = fluid density [kg/m³]
%   p = pressure [Pa]
%   ν = kinematic viscosity [m²/s]
%   f = external forces [m/s²]
%
% The OPERATOR SPLITTING approach solves these in steps:
%   1. Add external forces
%   2. Advection: solve ∂u/∂t + (u·∇)u = 0
%   3. Diffusion: solve ∂u/∂t = ν∇²u
%   4. Projection: enforce ∇·u = 0 by solving for pressure
%
% =========================================================================

%% ========================================================================
%  INITIALIZATION
% =========================================================================

clear;      % Remove all variables from MATLAB workspace
clc;        % Clear the command window
close all;  % Close any open figure windows

%% ========================================================================
%  SIMULATION PARAMETERS
% =========================================================================
% These parameters control the simulation behavior and can be adjusted

% --- Grid Parameters ---
grid_resolution = 50;  % Number of cells in each direction (NxN grid)
                       % Higher = more detail, but slower computation
                       % Typical values: 32, 64, 128, 256

% --- Time Parameters ---
time_step = 0.2;           % Size of each simulation time step [arbitrary units]
                           % Larger = faster but less accurate
                           % Smaller = more accurate but slower
total_frames = 300;        % Total number of frames to simulate
frames_to_save = 50;       % How many frames to save for later analysis

% --- Physical Parameters ---
viscosity_coefficient = 0.0001;  % Controls how "thick" the fluid is
                                 % 0 = no viscosity (inviscid)
                                 % Small = water-like
                                 % Large = honey-like

diffusion_coefficient = 0.0001;  % Controls how fast smoke spreads out
                                 % Independent of fluid velocity

%% ========================================================================
%  ALLOCATE MEMORY FOR SIMULATION ARRAYS
% =========================================================================
% We need three 2D arrays to represent the fluid state:
%   - velocity_x: horizontal component of velocity at each grid cell
%   - velocity_y: vertical component of velocity at each grid cell  
%   - density: smoke/dye density at each grid cell (what we visualize)

% Create NxN arrays filled with zeros
% zeros(rows, cols) creates a matrix of the specified size

velocity_x = zeros(grid_resolution, grid_resolution);  % u-component [m/s]
velocity_y = zeros(grid_resolution, grid_resolution);  % v-component [m/s]
density = zeros(grid_resolution, grid_resolution);     % smoke density [0-1]

%% ========================================================================
%  SETUP VISUALIZATION
% =========================================================================

% Create a new figure window for displaying the simulation
% 'Position' sets [left, bottom, width, height] in pixels
% 'Color' sets the background color ('k' = black)
figure_handle = figure('Position', [100, 100, 600, 600], ...
                       'Color', 'k', ...
                       'Name', 'Fluid Simulation');

% Select the 'hot' colormap for visualization
% 'hot' goes from black -> red -> yellow -> white
% This makes smoke look like fire/heat
colormap('hot');

%% ========================================================================
%  MAIN SIMULATION LOOP
% =========================================================================
% This loop runs once per frame, updating the fluid state each iteration

for current_frame = 1:total_frames
    
    %% ====================================================================
    %  STEP 1: ADD EXTERNAL FORCES AND SOURCES
    % =====================================================================
    % We add:
    %   - Smoke density at a source location (what we see)
    %   - Velocity to push the smoke upward (what makes it move)
    %   - Sideways velocity that varies over time (creates swirling)
    
    % --- Define Source Location ---
    % The source is at the bottom-center, oscillating left and right
    
    % Calculate the center column of the grid
    grid_center_x = round(grid_resolution / 2);  % round() converts to integer
    
    % Create horizontal oscillation using sine wave
    % sin() outputs values between -1 and +1
    % Multiply by amplitude to control how far it moves
    oscillation_amplitude = 8;  % Maximum displacement in grid cells
    oscillation_speed = 0.1;    % How fast it oscillates (radians per frame)
    horizontal_offset = oscillation_amplitude * sin(current_frame * oscillation_speed);
    
    % Final source position
    source_column = round(grid_center_x + horizontal_offset);  % x-position
    source_row = 5;  % y-position (near bottom, row 5 out of N)
    
    % --- Define Source Size ---
    source_radius = 3;  % Radius in grid cells (creates a circular source)
    
    % --- Add Source Values ---
    % Loop over all cells within the source region
    
    for row_offset = -source_radius : source_radius
        for col_offset = -source_radius : source_radius
            
            % Calculate distance from center of source (squared)
            distance_squared = row_offset^2 + col_offset^2;
            
            % Check if this point is inside the circular source
            is_inside_source_circle = (distance_squared <= source_radius^2);
            
            if is_inside_source_circle
                % Calculate actual grid indices
                target_row = source_row + row_offset;
                target_col = source_column + col_offset;
                
                % Check if indices are within grid bounds
                row_in_bounds = (target_row >= 1) && (target_row <= grid_resolution);
                col_in_bounds = (target_col >= 1) && (target_col <= grid_resolution);
                
                if row_in_bounds && col_in_bounds
                    % --- Add Smoke Density ---
                    % Increase density at this cell (clamped to max of 1 later)
                    smoke_injection_rate = 1.0;  % Amount of smoke to add per frame
                    density(target_row, target_col) = density(target_row, target_col) + smoke_injection_rate;
                    
                    % --- Add Upward Velocity ---
                    % Positive velocity_y pushes fluid upward in visualization
                    upward_force_strength = 5.0;  % Strength of upward push
                    velocity_y(target_row, target_col) = velocity_y(target_row, target_col) + upward_force_strength;
                    
                    % --- Add Oscillating Sideways Velocity ---
                    % This creates swirling motion
                    sideways_oscillation_speed = 0.08;  % Different from position oscillation
                    sideways_force_strength = 0.5 * sin(current_frame * sideways_oscillation_speed);
                    velocity_x(target_row, target_col) = velocity_x(target_row, target_col) + sideways_force_strength;
                end
            end
        end
    end
    
    %% ====================================================================
    %  STEP 2: DIFFUSE VELOCITY (Viscosity)
    % =====================================================================
    % Diffusion spreads velocity to neighboring cells, simulating viscosity.
	% Viscosity is a fluid's resistance to flow, essentially its "thickness" or internal friction.
    % A viscous fluid (like honey) has high diffusion - momentum spreads quickly.
    % An inviscid fluid (like water) has low diffusion.
    
    velocity_x = diffuse_field_iterative(velocity_x, viscosity_coefficient, time_step, grid_resolution, 1);
    velocity_y = diffuse_field_iterative(velocity_y, viscosity_coefficient, time_step, grid_resolution, 2);
    
    %% ====================================================================
    %  STEP 3: PROJECT VELOCITY (Enforce Incompressibility) - First Time
    % =====================================================================
    % After diffusion, velocity may have divergence (fluid "expanding" or
    % "compressing"). Projection removes this, enforcing ∇·u = 0.
    
    [velocity_x, velocity_y] = project_velocity_field(velocity_x, velocity_y, grid_resolution);
    
    %% ====================================================================
    %  STEP 4: ADVECT VELOCITY (Self-Advection)
    % =====================================================================
    % The velocity field moves itself! Each velocity component is transported
    % along the velocity field. We save the old velocity first since both
    % components need to be advected using the SAME velocity field.
    
    velocity_x_old = velocity_x;  % Save copy before modification
    velocity_y_old = velocity_y;  % Save copy before modification
    
    % Advect both velocity components using the OLD velocity field
    velocity_x = advect_field_semilagrangian(velocity_x_old, velocity_x_old, velocity_y_old, time_step, grid_resolution);
    velocity_y = advect_field_semilagrangian(velocity_y_old, velocity_x_old, velocity_y_old, time_step, grid_resolution);
    
    %% ====================================================================
    %  STEP 5: PROJECT VELOCITY (Second Time)
    % =====================================================================
    % Advection can introduce divergence, so we project again.
    
    [velocity_x, velocity_y] = project_velocity_field(velocity_x, velocity_y, grid_resolution);
    
    %% ====================================================================
    %  STEP 6: DIFFUSE DENSITY (Smoke Spreading)
    % =====================================================================
    % Smoke naturally spreads out over time due to diffusion.
    
    density = diffuse_field_iterative(density, diffusion_coefficient, time_step, grid_resolution, 0);
    
    %% ====================================================================
    %  STEP 7: ADVECT DENSITY (Move Smoke with Flow)
    % =====================================================================
    % The smoke is carried along by the velocity field.
    
    density = advect_field_semilagrangian(density, velocity_x, velocity_y, time_step, grid_resolution);
    
    %% ====================================================================
    %  STEP 8: POST-PROCESSING
    % =====================================================================
    
    % --- Fade Smoke Over Time ---
    % Multiply by a factor slightly less than 1 to gradually reduce density
    % This prevents smoke from accumulating forever
    fade_rate = 0.995;  % Retain 99.5% of density each frame
    density = density * fade_rate;
    
    % --- Clamp Density to Valid Range ---
    % Ensure density stays between 0 and 1
    density = max(0, density);  % No negative density
    density = min(1, density);  % No density above 1
    
    %% ====================================================================
    %  STEP 9: VISUALIZATION
    % =====================================================================
    
    % Display density field as a color image
    % imagesc() scales data to fit the colormap
    % Second argument [0, 0.5] sets the color range (0=black, 0.5=white)
    imagesc(density, [0, 0.5]);
    
    % Set axis properties for nice visualization
    axis equal;   % Make grid cells square (no stretching)
    axis tight;   % Remove whitespace around the image
    axis off;     % Hide axis tick marks and labels
    
    % Add title showing current frame number
    title(sprintf('Frame %d / %d', current_frame, total_frames), ...
          'Color', 'w', ...      % White text
          'FontSize', 14);       % Font size in points
    
    % Force MATLAB to update the figure immediately
    % Without drawnow, MATLAB may buffer drawing commands
    drawnow;

    % Save specific frames as PNG
    if ismember(current_frame, [10, 75, 150, 285])
        saveas(gcf, sprintf('container_ex_resolution_%03d_frame_%03d.png', grid_resolution, current_frame));
    end
    
    % Small pause for smoother animation
    pause(0.02);  % Pause for 20 milliseconds
    
end  % End of main simulation loop

%% ========================================================================
%  SIMULATION COMPLETE
% =========================================================================
disp('Simulation finished!');


%% ########################################################################
%  FUNCTION DEFINITIONS
%  ########################################################################
%  Below are the three core functions that implement the fluid solver.
%  Each function has extensive documentation explaining the math and code.


%% ========================================================================
%  FUNCTION: diffuse_field_iterative
% =========================================================================
%
% PURPOSE:
%   Solves the diffusion equation to spread field values to neighbors.
%   This simulates viscosity (for velocity) or physical diffusion (for density).
%
% MATHEMATICAL BACKGROUND:
%   The diffusion equation is:
%       ∂f/∂t = k · ∇²f
%   
%   Where:
%       f = the field being diffused (e.g., velocity or density)
%       k = diffusion coefficient
%       ∇²f = Laplacian of f = ∂²f/∂x² + ∂²f/∂y²
%   
%   The Laplacian measures how different a cell is from its neighbors.
%   Diffusion makes each cell more similar to its neighbors over time.
%
% NUMERICAL METHOD:
%   We use an IMPLICIT scheme for stability. Instead of:
%       f_new = f_old + dt·k·∇²f_old    (explicit - can be unstable)
%   
%   We solve:
%       f_new - dt·k·∇²f_new = f_old    (implicit - always stable)
%   
%   The Laplacian is discretized using finite differences:
%       ∇²f ≈ (f_left + f_right + f_up + f_down - 4·f_center) / h²
%   
%   Substituting and rearranging for f_center:
%       f_center = (f_old + a·(f_left + f_right + f_up + f_down)) / (1 + 4a)
%   
%   Where a = dt·k/h² is the diffusion parameter, and h = 1/N.
%   
%   We solve this iteratively using Gauss-Seidel relaxation.
%
% INPUTS:
%   field_initial    - 2D array (NxN) of values to diffuse
%   diffusion_coeff  - Diffusion coefficient k (higher = more spreading)
%   delta_time       - Time step dt
%   N                - Grid size
%
% OUTPUT:
%   field_diffused   - 2D array (NxN) after diffusion

function field_diffused = diffuse_field_iterative(field_initial, diffusion_coeff, delta_time, N, ind)
    
    % --- Calculate diffusion parameter ---
    % a = dt · k · N²
    % The N² factor comes from the grid spacing h = 1/N in the Laplacian
    diffusion_parameter = delta_time * diffusion_coeff * N * N;
    
    % --- Initialize output with input values ---
    % We'll iteratively update this array
    field_diffused = field_initial;
    
    % --- Set number of Gauss-Seidel iterations ---
    % More iterations = more accurate solution
    % Typically 20-50 is sufficient for good results
    num_gauss_seidel_iterations = 20;
    
    % --- Gauss-Seidel Iteration ---
    % Repeatedly update each cell based on its neighbors
    for iteration = 1:num_gauss_seidel_iterations
        
        % Loop over all INTERIOR cells (skip boundaries)
        % Boundaries are rows 1 and N, columns 1 and N
        for row = 2:(N-1)
            for col = 2:(N-1)
                
                % Get values from neighboring cells
                value_above = field_diffused(row-1, col);  % Cell above (row-1)
                value_below = field_diffused(row+1, col);  % Cell below (row+1)
                value_left  = field_diffused(row, col-1);  % Cell to left (col-1)
                value_right = field_diffused(row, col+1);  % Cell to right (col+1)
                
                % Sum of all four neighbors
                neighbor_sum = value_above + value_below + value_left + value_right;
                
                % Get the original value at this cell
                original_value = field_initial(row, col);
                
                % Apply the Gauss-Seidel update formula:
                % f_new = (f_old + a·(sum of neighbors)) / (1 + 4a)
                field_diffused(row, col) = (original_value + diffusion_parameter * neighbor_sum) / ...
                                           (1 + 4 * diffusion_parameter);
            end
        end
        
        % --- Apply Boundary Conditions ---
        % Copy values from interior to boundaries (Neumann BC: zero gradient)
        field_diffused = apply_boundary_conditions(field_diffused, N, ind);
        
    end  % End Gauss-Seidel iterations
    
end  % End function diffuse_field_iterative


%% ========================================================================
%  FUNCTION: advect_field_semilagrangian
% =========================================================================
%
% PURPOSE:
%   Moves (advects) a field along the velocity field using semi-Lagrangian
%   backward tracing. This is the core of how fluid properties move.
%
% MATHEMATICAL BACKGROUND:
%   The advection equation is:
%       ∂f/∂t + u·∇f = 0
%   
%   This says: "f is transported along the velocity field u"
%   
%   In Lagrangian terms: if you follow a fluid particle, its f value
%   doesn't change (it's just carried along).
%
% NUMERICAL METHOD:
%   SEMI-LAGRANGIAN advection (backward particle tracing):
%   
%   For each grid cell at position x:
%   1. Trace BACKWARD along the velocity: x_source = x - u·dt
%   2. Find the field value at x_source (using interpolation)
%   3. Copy that value to the current cell
%   
%   Why backward? Because we know where we ARE but need to find where
%   the fluid CAME FROM. Forward tracing would scatter values unevenly.
%   
%   This method is UNCONDITIONALLY STABLE - it never "explodes" even
%   with large velocities or time steps. The trade-off is some numerical
%   diffusion (smoothing).
%
% INPUTS:
%   field_old   - 2D array (NxN) to be advected
%   velocity_x  - 2D array (NxN) of x-velocities
%   velocity_y  - 2D array (NxN) of y-velocities
%   delta_time  - Time step dt
%   N           - Grid size
%
% OUTPUT:
%   field_new   - 2D array (NxN) after advection

function field_new = advect_field_semilagrangian(field_old, velocity_x, velocity_y, delta_time, N)
    
    % --- Initialize output array ---
    field_new = zeros(N, N);
    
    % --- Calculate backtracing scale factor ---
    % dt0 = dt · N scales velocity to grid units
    % Velocity of 1 will move approximately 1 cell per time step
    backtrack_time_scale = delta_time * N;
    
    % --- Process each interior cell ---
    % Skip boundaries (handled separately)
    for row = 2:(N-1)
        for col = 2:(N-1)
            
            % --- Step 1: Get velocity at current cell ---
            vel_x_here = velocity_x(row, col);  % x-component of velocity
            vel_y_here = velocity_y(row, col);  % y-component of velocity
            
            % --- Step 2: Trace backward to find source position ---
            % source = current - velocity * time
            % In grid coordinates: position goes from 1 to N
            % Note that it is assumed the grid is a unit square size 1x1 as
            % defined in the grid spacing parameter. Thus, if I want to see
            % the displacement Δx = u⋅dt in grid cells, I need to divide
            % by cell size h = 1/N (where 1 is the unit square grid size, 
            % and N is the number of cells), resulting in u⋅dt⋅N
            source_col = col - backtrack_time_scale * vel_x_here;  % x-direction
            source_row = row - backtrack_time_scale * vel_y_here;  % y-direction
            
            % --- Step 3: Clamp source position to grid bounds ---
            % Ensure that the source point remains within a region where 
            % we can safely sample four neighboring grid cells
            minimum_position = 1.5;      % Index slightly inside grid (for interpolation)
            maximum_position = N - 0.5;  % Index slightly inside grid
            
            source_col = max(minimum_position, min(maximum_position, source_col));
            source_row = max(minimum_position, min(maximum_position, source_row));
            
            % --- Step 4: Bilinear interpolation ---
            % The source position is generally not at a grid point,
            % so we interpolate between the 4 surrounding cells
            
            % Find integer indices of the 4 surrounding cells
            col_left  = floor(source_col);  % Left column index >= 1
            col_right = col_left + 1;       % Right column index
            row_top   = floor(source_row);  % Top row index <= N
            row_bottom = row_top + 1;       % Bottom row index
            % Remark: The y-axis in the coordinate system used points to the
            % core of the earth.
            
            % Calculate interpolation weights (fractional parts)
            weight_right = source_col - col_left;  % Weight for right cells
            weight_left  = 1 - weight_right;       % Weight for left cells
            weight_bottom = source_row - row_top;  % Weight for bottom cells
            weight_top    = 1 - weight_bottom;     % Weight for top cells
            
            % Get values at the 4 surrounding cells
            value_top_left     = field_old(row_top, col_left);
            value_top_right    = field_old(row_top, col_right);
            value_bottom_left  = field_old(row_bottom, col_left);
            value_bottom_right = field_old(row_bottom, col_right);
            
            % Perform bilinear interpolation
            % First interpolate in x-direction for top and bottom rows
            value_top    = weight_left * value_top_left    + weight_right * value_top_right;
            value_bottom = weight_left * value_bottom_left + weight_right * value_bottom_right;
            
            % Then interpolate in y-direction
            interpolated_value = weight_top * value_top + weight_bottom * value_bottom;
            
            % --- Step 5: Assign interpolated value to output ---
            field_new(row, col) = interpolated_value;
            
        end  % End column loop
    end  % End row loop
    
    % --- Apply boundary conditions ---
    field_new = apply_boundary_conditions(field_new, N, 0);
    
end  % End function advect_field_semilagrangian


%% ========================================================================
%  FUNCTION: project_velocity_field
% =========================================================================
%
% PURPOSE:
%   Makes the velocity field divergence-free (incompressible) by solving
%   for pressure and subtracting its gradient from velocity.
%
% MATHEMATICAL BACKGROUND:
%   For incompressible fluids, mass conservation requires:
%       ∇·u = ∂u/∂x + ∂v/∂y = 0
%   
%   If the velocity field has non-zero divergence, we decompose it using
%   the HELMHOLTZ-HODGE DECOMPOSITION:
%       u = u_incompressible + ∇p
%   
%   Where:
%       u_incompressible has zero divergence (what we want)
%       ∇p is the curl-free (irrotational) part we remove
%   
%   Taking divergence of both sides:
%       ∇·u = ∇·u_incompressible + ∇²p
%       ∇·u = 0 + ∇²p
%       ∇²p = ∇·u
%   
%   This is the POISSON EQUATION for pressure!
%   We solve it, then compute: u_new = u_old - ∇p
%
% NUMERICAL METHOD:
%   1. Compute divergence using central differences:
%      ∇·u ≈ (u(i,j+1) - u(i,j-1))/(2h) + (v(i+1,j) - v(i-1,j))/(2h)
%   
%   2. Solve Poisson equation using Gauss-Seidel iteration:
%      p(i,j) = (div(i,j) + p(i-1,j) + p(i+1,j) + p(i,j-1) + p(i,j+1)) / 4
%   
%   3. Subtract pressure gradient from velocity:
%      u_new = u_old - ∂p/∂x
%      v_new = v_old - ∂p/∂y
%
% INPUTS:
%   velocity_x_in  - 2D array (NxN) of x-velocities
%   velocity_y_in  - 2D array (NxN) of y-velocities
%   N              - Grid size
%
% OUTPUTS:
%   velocity_x_out - 2D array (NxN) of corrected x-velocities
%   velocity_y_out - 2D array (NxN) of corrected y-velocities

function [velocity_x_out, velocity_y_out] = project_velocity_field(velocity_x_in, velocity_y_in, N)
    
    % --- Initialize working arrays ---
    divergence = zeros(N, N);  % Divergence of velocity field
    pressure   = zeros(N, N);  % Pressure field (to be solved)
    
    % --- Grid spacing ---
    % We use h = 1/N (normalized grid)
    grid_spacing = 1.0 / N;
    
    %% STEP 1: Compute divergence of velocity field
    % ∇·u = ∂u/∂x + ∂v/∂y
    % Using central differences with spacing h = 1/N
    
    for row = 2:(N-1)
        for col = 2:(N-1)
            
            % Central difference for ∂u/∂x
            % (u at right neighbor - u at left neighbor) / (2h)
            du_dx = (velocity_x_in(row, col+1) - velocity_x_in(row, col-1)) / (2 * grid_spacing);
            
            % Central difference for ∂v/∂y
            % (v at bottom neighbor - v at top neighbor) / (2h)
            dv_dy = (velocity_y_in(row+1, col) - velocity_y_in(row-1, col)) / (2 * grid_spacing);
            
            % Divergence = sum of partial derivatives
            divergence(row, col) = du_dx + dv_dy;
            
        end
    end
    
    %% STEP 2: Solve Poisson equation ∇²p = ∇·u using Gauss-Seidel to find the pressure
	% The continuous Poisson equation is: ∇²p = f
	% Using the central finite difference logic, the second derivative in the $x$-direction is:
	% ∂²p/∂x² ≈ ( p_{i+1,j} − 2p_{i,j} + p_{i−1,j} ) / h²
    % Adding the y-direction derivative, results in the following form for the discrete Poisson equation is:
    % (p_left + p_right + p_up + p_down - 4·p_center) / h² = divergence
    %
    % Rearranging:
    % p_center = (divergence·h² + p_left + p_right + p_up + p_down) / 4
    %
    % With our scaling: p_center = (-divergence + neighbors) / 4
    
    num_pressure_iterations = 20;  % Iterations for pressure solver
    
    for iteration = 1:num_pressure_iterations
        
        for row = 2:(N-1)
            for col = 2:(N-1)
                
                % Get pressure from neighboring cells
                pressure_above = pressure(row-1, col);
                pressure_below = pressure(row+1, col);
                pressure_left  = pressure(row, col-1);
                pressure_right = pressure(row, col+1);
                
                % Sum of neighboring pressures
                neighbor_pressure_sum = pressure_above + pressure_below + ...
                                       pressure_left + pressure_right;
                
                % Get divergence at this cell (acts as source term)
                div_here = divergence(row, col);
                
                % Gauss-Seidel update for pressure
                % Negative sign because we're solving ∇²p = div, not -∇²p = div
                pressure(row, col) = (neighbor_pressure_sum - div_here * grid_spacing * grid_spacing) / 4;
                
            end
        end
        
        % Apply boundary conditions to pressure
        pressure = apply_boundary_conditions(pressure, N, 0);
        
    end
    
    %% STEP 3: Subtract pressure gradient from velocity
    % u_new = u_old - ∂p/∂x
    % v_new = v_old - ∂p/∂y
    
    % Start with input velocities
    velocity_x_out = velocity_x_in;
    velocity_y_out = velocity_y_in;
    
    for row = 2:(N-1)
        for col = 2:(N-1)
            
            % Compute pressure gradient using central differences
            % ∂p/∂x = (p_right - p_left) / (2h)
            dp_dx = (pressure(row, col+1) - pressure(row, col-1)) / (2 * grid_spacing);
            
            % ∂p/∂y = (p_bottom - p_top) / (2h)
            dp_dy = (pressure(row+1, col) - pressure(row-1, col)) / (2 * grid_spacing);
            
            % Subtract gradient from velocity
            velocity_x_out(row, col) = velocity_x_in(row, col) - dp_dx;
            velocity_y_out(row, col) = velocity_y_in(row, col) - dp_dy;
            
        end
    end
    
    % Apply boundary conditions to output velocities
    velocity_x_out = apply_boundary_conditions(velocity_x_out, N, 1);
    velocity_y_out = apply_boundary_conditions(velocity_y_out, N, 2);
    
end  % End function project_velocity_field


%% ========================================================================
%  FUNCTION: apply_boundary_conditions
% =========================================================================
%
% PURPOSE:
%   Sets values at the grid boundaries. Uses simple Neumann boundary
%   conditions (zero normal derivative) by copying from interior cells.
%
% BOUNDARY TYPES:
%   - Neumann (used here): ∂f/∂n = 0 (zero gradient at boundary)
%     Implemented by copying adjacent interior values to boundary
%   
%   - Dirichlet (not used): f = constant at boundary
%     Would set boundary values to a fixed number
%
% INPUTS:
%   field_in  - 2D array (NxN) to apply BCs to
%   N         - Grid size
%   ind       - Indicator for the field type:
%                                            - ind = 0 for density
%                                            - ind = 1 for velocity_x
%                                            - ind = 2 for velocity_y
%
% OUTPUT:
%   field_out - 2D array (NxN) with boundary conditions applied

function field_out = apply_boundary_conditions(field_in, N, ind)
    
    % Start with input field
    field_out = field_in;
    
    % --- Top boundary (row 1) ---
    % Copy from row 2 (first interior row)
    field_out(1, :) = field_out(2, :);
    
    % --- Bottom boundary (row N) ---
    % Copy from row N-1 (last interior row)
    field_out(N, :) = field_out(N-1, :);
    
    % --- Left boundary (column 1) ---
    % Copy from column 2 (first interior column)
    field_out(:, 1) = field_out(:, 2);
    
    % --- Right boundary (column N) ---
    % Copy from column N-1 (last interior column)
    field_out(:, N) = field_out(:, N-1);

    % If field is horizontal velocity (velocity_x)
    % Invert at left and right boundaries to stop flow "through" the wall
    if ind == 1
        field_out(:, 1) = -field_out(:, 2);  % Left wall inversion
        field_out(:, N) = -field_out(:, N-1); % Right wall inversion
        % The top and bottom field values were already copied (parallel 
        % slip)
    % If field is vertical velocity (velocity_y)
    % Invert at top and bottom boundaries to stop flow "through" the wall
    elseif ind == 2
        % If field is horizontal velocity (velocity_x)
        % Invert at top and bottom boundaries to stop flow "through" the 
        % wall
        field_out(1, :) = field_out(2, :);    % Top wall inversion
        field_out(N, :) = field_out(N-1, :);  % Bottom wall inversion
        % The left and right field values were already copied (parallel 
                % slip)
    end
    % Note: For density we just copy all field values, so no need to take
    % special action.
    
    % --- Corner cells ---
    % Average of the two adjacent edge values
    
    % Top-left corner
    field_out(1, 1) = 0.5 * (field_out(1, 2) + field_out(2, 1));
    
    % Top-right corner
    field_out(1, N) = 0.5 * (field_out(1, N-1) + field_out(2, N));
    
    % Bottom-left corner
    field_out(N, 1) = 0.5 * (field_out(N-1, 1) + field_out(N, 2));
    
    % Bottom-right corner
    field_out(N, N) = 0.5 * (field_out(N-1, N) + field_out(N, N-1));
    
end  % End function apply_boundary_conditions
