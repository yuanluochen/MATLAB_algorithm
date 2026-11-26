% matlab 矩阵转换成c语言数组
mat = CFRP_ss_D.A;
fid = fopen('array.c', 'w');
fprintf(fid, 'const double A[%d][%d] = {\n', size(mat,1), size(mat,2));
for i = 1:size(mat,1)
    fprintf(fid, '    {');
    fprintf(fid, '%.6f, ', mat(i, 1:end-1));
    fprintf(fid, '%.6f', mat(i, end));
    fprintf(fid, '},\n');
end
fprintf(fid, '};\n');
fclose(fid);