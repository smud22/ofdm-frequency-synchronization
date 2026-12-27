function symbols = qpskModulate(bits)
signs = 1 - 2 * double(bits(:));
symbols = complex(signs(1:2:end), signs(2:2:end)) / sqrt(2);
end
