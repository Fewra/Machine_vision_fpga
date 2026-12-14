    function color_object_tracking
    % Track one blue object using a webcam. FPGA-friendly RGB thresholding.
    % Close the figure to stop. Requires MATLAB Support Package for USB Webcams. 
        
        CAMERA_INDEX = 1;
        T_B = 10;
        T_BR = 6;
        T_BG = 5;
        MIN_AREA = 200;
    
        % Camera initialization
        cameras = webcamlist;
        disp(cameras);
        if isempty(cameras)
            error('No webcam detected')
        end
    
        cam = webcam(CAMERA_INDEX);
        cam.Resolution = '640x480';
    
        frame = snapshot(cam);
        [H, W, ~] = size(frame);
        fprintf('Camera: %s, resolution: %dx%d\n', cam.Name, W, H);
    
        % Create a separate window
        fig = figure('Name', 'Color object tracking', 'NumberTitle','off');
    
        % main video
        axVideo = subplot(1,2,1);
        hVideo = image(axVideo, [0 W-1], [0 H-1], frame);
        axis(axVideo, 'image');
        set(axVideo, 'YDir', 'reverse', 'XLim', [-0.5 W-0.5], ...
            'YLim', [-0.5 H-0.5]);
        hold(axVideo, 'on');
    
        % rectangle
        hBox = rectangle('Parent', axVideo, 'Position', [0 0 1 1], ...
            'EdgeColor', 'g', 'LineWidth', 2, 'Visible', 'off');
    
        % center point
        hCenter = plot(axVideo, NaN, NaN, 'g+', 'MarkerSize', 16, 'LineWidth', 2);
    
        hTitle = title(axVideo, 'Searching...');
    
        % binary mask
        axMask = subplot(1,2,2);
        hMask = imagesc(axMask, [0 W-1], [0 H-1], zeros(H,W), [0 1]);
        axis(axMask, 'image');
        set(axMask, 'YDir', 'reverse', 'XLim', [-0.5 W-0.5], ...
            'YLim', [-0.5 H-0.5]);
        colormap(axMask, gray(2));
        title(axMask, 'Blue object mask');
    
        % main cycle
        while isgraphics(fig)
            frame = snapshot(cam);

            if ~isgraphics(fig)
                break;
            end
    
            r = frame(:,:,1);
            g = frame(:,:,2);
            b = frame(:,:,3);

            r5 = bitshift(r, -3);
            g5 = bitshift(g, -3);
            b5 = bitshift(b, -3);
    
            R = int16(r5);
            G = int16(g5);
            B = int16(b5);
    
            % Color segmentation
            mask = (B >= T_B) & ((B-G) >= T_BG) & ((B-R) >= T_BR);
            [rows, cols] = find(mask);
            A = numel(cols);
            set(hVideo, 'CData', frame);
            set(hMask, 'CData', double(mask));
    
            if A >= MIN_AREA
                % Convert MATLAB indices to zero-based FPGA coordinates.
                x = cols - 1;
                y = rows - 1;
                xmin = min(x); xmax = max(x);
                ymin = min(y); ymax = max(y);
                Sx = sum(x); Sy = sum(y);
                center = floor([Sx Sy] / A);
    
                % Display bounding box and center of mass.
                set(hBox, 'Position', [xmin-0.5 ymin-0.5 ...
                    xmax-xmin+1 ymax-ymin+1], 'Visible', 'on');
    
                set(hCenter, 'XData', center(1), 'YData', center(2));
    
                set(hTitle, 'String', sprintf( ...
                    'Sx: %d | Sy: %d | Center: (%d,%d) | A: %d px', ...
                    Sx, Sy, center(1), center(2), A));
            else
                % Object not detected: remove overlays.
                set(hBox, 'Visible', 'off');
                set(hCenter, 'XData', NaN, 'YData', NaN);
    
                set(hTitle, 'String', sprintf( ...
                    'Object not detected | A: %d px', A));
            end
    
            drawnow limitrate;
        end
        clear cam;
    end