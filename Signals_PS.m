clc; clearvars;

%% Tunable Parameters:

image_path = "cursed_schematic_01.png";
median_kernel = [3, 3];
notch_radius = 18;
threshold_std = 2;

%% Section 0: Importing the images

I = imread(image_path);

if (ndims(I) == 3)
    I = rgb2gray(I); % Converting to grayscale if the image is RGB
end 

%% Section 1: Spatial Filtering

I_medfilt = medfilt2(I, median_kernel);

%% Section 2: Frequency analysis - 2D FFT 

I_fft = fft2(I_medfilt);
I_fft_shifted = fftshift(I_fft);
magnitude_spectrum = log(1 + abs(I_fft_shifted));
imshow(magnitude_spectrum, []);
colormap('jet');
colorbar;

% Making a mask
% Creating a circular mask to filter out periodic noise
[rows, cols] = size(I);
center_row = round(rows / 2);
center_col = round(cols / 2);
[x, y] = meshgrid(1:cols, 1:rows);

% Mask 1: Circular Mask 
% 1: inside notch_radius
% 0: elsewhere

radius = notch_radius; 
mask1 = sqrt((x - center_col).^2 + (y - center_row).^2) <= radius;

% Mask 2: Threshold Mask
% 1: when intensity < (mean + threshold_std * std)
% 0: when intensity > (mean + threshold_std * std)

spike_threshold = mean(magnitude_spectrum(:)) + threshold_std*std(magnitude_spectrum(:));
is_spike = magnitude_spectrum > spike_threshold;
mask2 = ~is_spike;

% Final Mask: 
% Boolean sum of mask1 and mask2

mask_final = mask1 | mask2;

%% Section 3: Image Reconstruction - IFFT

% Applying the mask to the shifted FFT
I_fft_filtered = I_fft_shifted .* mask_final;

% Reconstructing the image using IFFT
I_fft_reconstructed = ifft2(ifftshift(I_fft_filtered));
I_reconstructed = real(I_fft_reconstructed);

%% Final Output: 5-panel figure

figure('Name', 'Restoration Pipeline', 'Position', [100 100 1000 700]);

% Panel 1: Original corrupted image
subplot(2, 3, 1);
imshow(I); colormap(gca, 'gray');
title('1. Original Corrupted Image');

% Panel 2: After spatial (median) filtering
subplot(2, 3, 2);
imshow(I_medfilt); colormap(gca, 'gray');
title('2. After Spatial Filtering');

% Panel 3: 2D FFT magnitude spectrum
subplot(2, 3, 3);
imshow(magnitude_spectrum, []); colormap(gca, 'jet'); colorbar;
title('3. FFT Magnitude Spectrum');

% Panel 4: Frequency mask
subplot(2, 3, 4);
imshow(mask_final); colormap(gca, 'gray');
title('4. Frequency Mask');

% Panel 5: Final restored image
subplot(2, 3, 5);
imshow(I_reconstructed, []); colormap(gca, 'gray');
title('5. Restored Image');

% Bonus panel 
% Blueprint-colorized version of the restored image
subplot(2, 3, 6);
n = 256;
blueprint_cmap = [linspace(0.00, 0.35, n)', linspace(0.05, 0.55, n)', linspace(0.20, 0.95, n)'];
imagesc(I_reconstructed);
colormap(gca, blueprint_cmap);
axis image off;
title('Bonus: Colorized Blueprint');

sgtitle("FINAL OUTPUTS")

%% Exporting image

exportgraphics(gcf, 'restored_' + string(image_path), 'Resolution', 300);
