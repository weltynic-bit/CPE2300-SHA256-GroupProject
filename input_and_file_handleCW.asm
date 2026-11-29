.data
file_data: .space 64
prompt: .asciz "Enter File Path: "
file_path: .space 256
filename: .asciz "C:/Users/wjnt/Desktop/New Text Document.txt"
file_error_text: .asciz "File does not exist!"

# K constant table, DO NOT TOUCH, necessary set numbers required for hash computation
k_const:
    .word 0x428a2f98, 0x71374491, 0xb5c0fbcf, 0xe9b5dba5, 0x3956c25b, 0x59f111f1, 0x923f82a4, 0xab1c5ed5, 0xd807aa98, 0x12835b01, 0x243185be, 0x550c7dc3, 0x72be5d74, 0x80deb1fe, 0x9bdc06a7, 0xc19bf174, 
    	0xe49b69c1, 0xefbe4786, 0x0fc19dc6, 0x240ca1cc, 0x2de92c6f, 0x4a7484aa, 0x5cb0a9dc, 0x76f988da, 0x983e5152, 0xa831c66d, 0xb00327c8, 0xbf597fc7, 0xc6e00bf3, 0xd5a79147, 0x06ca6351, 0x14292967,
	0x27b70a85, 0x2e1b2138, 0x4d2c6dfc, 0x53380d13, 0x650a7354, 0x766a0abb, 0x81c2c92e, 0x92722c85, 0xa2bfe8a1, 0xa81a664b, 0xc24b8b70, 0xc76c51a3, 0xd192e819, 0xd6990624, 0xf40e3585, 0x106aa070,
	0x19a4c116, 0x1e376c08, 0x2748774c, 0x34b0bcb5, 0x391c0cb3, 0x4ed8aa4a, 0x5b9cca4f, 0x682e6ff3, 0x748f82ee, 0x78a5636f, 0x84c87814, 0x8cc70208, 0x90befffa, 0xa4506ceb, 0xbef9a3f7, 0xc67178f2

.text
.globl main
main:
jal initialization # includes opening file, saving file descriptor, etc

# start loop
main_loop:
jal file_read
# insert hash alg here
j main_loop
# end loop
# loop will break with lasst message subroutines with a branch instruction

initialization: # start of initialization of program, ran once
li s8, 0x6a09e667 # initial a val (sqrt2)
li s9, 0xbb67ae85 # initial b val (sqrt3)
li s10, 0x3c6ef372 # initial c val (sqrt5)
li s11, 0xa54ff53a # initial d val (sqrt7)
li t3, 0x510e527f # initial e val (sqrt11)
li t4, 0x9b05688c # initial f val (sqrt13)
li t5, 0x1f83d9ab # initial g val (sqrt17)
li t6, 0x5be0cd19 # initial h val (sqrt19)

input:
# Print prompt
la a0, prompt
li a7, 4 # print string
ecall

# Read filename
la a0, file_path # pointer to where file path will be stored
li a1, 256 # max length
li a7, 8 # take string input from user
ecall

#remove new line from input string
remove_newline:
la a0, file_path
rnl_loop:
lbu a1, 0(a0)
beqz a1, rnl_end # exit if null reached
li t1, 10 # ascii new line
beq a1, t1, delete_newline # remove new line and exit
addi a0, a0, 1
j rnl_loop
delete_newline:
sb zero, 0(a0)
rnl_end:

#argc_test: # argv stored at top of stack when program run, 0(sp) = argc: arg count, 4(sp) = argv(0): program name, 8(sp) = argv(1): file path
# a0 - a7 and s0 - s7 used for file read and message schedule
#lw s0, 0(sp)
#li s1, 2 # if argc < 2, error 1 (too few arguments [add error text?])
#blt s0, s1, exit_error1

file_open:
la a0, file_path
li a1, 0 # set to read only
li a7, 1024 # open file at pointer in a1
ecall
bltz a0, exit_error1.1 #a0 is possitive if successful and negative if failed

store_file_descriptor:
# a0 - file descriptor: used for reading from the file (from file_open)
addi sp, sp, -4
sw a0, 0(sp)
ret

# end of initialization

# start of message schedule forming loop

file_read: # outputs 64 bytes of file data to t1 and bytes read to a0
lw a0, 0(sp) # load file descriptor from stack
la a1, file_data # spaces defined globally (address to store file data at)
li a2, 64 # bytes to read
li a7, 63 # read 64 bytes of file at file descriptor
ecall
mv t1, a1

# insert conditional stastements here for a0 < 64 and a0 < 56

# debug print bytes read
#li a7, 1 # print int
#ecall

store_ret_addr:
addi sp, sp, -4
sw ra, 0(sp)

message_schedule_form:
jal big_endian_word_load # W[0]
mv a0, s7
jal big_endian_word_load # W[1]
mv a1, s7
jal big_endian_word_load # W[2]
mv a2, s7
jal big_endian_word_load # W[3] 
mv a3, s7
jal big_endian_word_load # W[4] 
mv a4, s7
jal big_endian_word_load # W[5]
mv a5, s7
jal big_endian_word_load # W[6] 
mv a6, s7
jal big_endian_word_load # W[7] 
mv a7, s7
jal big_endian_word_load # W[8] 
mv s0, s7
jal big_endian_word_load # W[9] 
mv s1, s7
jal big_endian_word_load # W[10] 
mv s2, s7
jal big_endian_word_load # W[11] 
mv s3, s7
jal big_endian_word_load # W[12] 
mv s4, s7
jal big_endian_word_load # W[13]
mv s5, s7
jal big_endian_word_load # W[14]
mv s6, s7
jal big_endian_word_load # W[15]

la t0, k_const # reset k_const pointer for use in alg, will be incremented by 4 bytes for each const

get_main_ret:
lw ra, 0(sp) # pull ret addr from stack
addi sp, sp, 4 # unallocate 4 bytes on stack
ret
#j exit_noerror

# end message schedule loop

big_endian_word_load: # requires data address at t1, stores word to s7 (W[15]) (overwrites data at s7)
slli s7, s7, 8 # shift data left 8
lbu t2, 0(t1)
or s7, s7, t2
addi t1, t1, 1 # advances to next byte

# ran 4 times for 32 bits of data
slli s7, s7, 8 
lbu t2, 0(t1)
or s7, s7, t2
addi t1, t1, 1 

slli s7, s7, 8 
lbu t2, 0(t1)
or s7, s7, t2
addi t1, t1, 1 

slli s7, s7, 8 
lbu t2, 0(t1)
or s7, s7, t2
addi t1, t1, 1 
ret

exit_noerror: # code 0
li a0, 0
li a7, 93
ecall

exit_error1.1: # file failed to open (file desrciptor < 0)
la a0, file_error_text
li a7, 4 # print string
ecall

li a0, 1
li a7, 93
ecall