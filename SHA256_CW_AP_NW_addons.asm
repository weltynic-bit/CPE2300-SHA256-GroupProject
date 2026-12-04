.data
file_data: .space 64
prompt: .asciz "Enter File Path: "
file_path: .space 256
filename: .asciz "C:/Users/cayde/Desktop/New Text Document.txt"
file_error_text: .asciz "File does not exist! \n"
read_error_text: .asciz "File failed to read!"
hash_text: .asciz "SHA256 file hash: "
restart_text: .asciz "Compute another file hash? (y/n) "
restart_error: .asciz "Not a valid input! \n"
restart_mem: .space 256
compare_text: .asciz "Compare file hash? (y/n) "
compare_mem: .space 256
compare_prompt: .asciz "File hash for comparison: "
equal_text: .asciz "File hashes are equal! \n"
not_equal_text: .asciz "File hashes are NOT equal! \n"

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
jal sha256algorithm
j main_loop
# end loop
# loop will break with last message subroutines with a branch instruction

initialization: # start of initialization of program, ran once
addi sp, sp, -116 # 32 bytes for h0 - h7, 4 bytes for fd, 8 bytes for file length, 4 for bytes read, 64 hash comparison
li s8, 0x6a09e667 # initial a val (sqrt2)
li s9, 0xbb67ae85 # initial b val (sqrt3)
li s10, 0x3c6ef372 # initial c val (sqrt5)
li s11, 0xa54ff53a # initial d val (sqrt7)
li t3, 0x510e527f # initial e val (sqrt11)
li t4, 0x9b05688c # initial f val (sqrt13)
li t5, 0x1f83d9ab # initial g val (sqrt17)
li t6, 0x5be0cd19 # initial h val (sqrt19)

sw s8, 0(sp) # store h0
sw s9, 4(sp) # store h1
sw s10, 8(sp) # store h2
sw s11, 12(sp) # store h3
sw t3, 16(sp) # store h4
sw t4, 20(sp) # store h5
sw t5, 24(sp) # store h6
sw t6, 28(sp) # store h7

sw zero, 36(sp) # initialize file length registers to be 0
sw zero, 40(sp)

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
beq a1, t1, delete_newline # remove new line
addi a0, a0, 1
j rnl_loop
delete_newline:
sb zero, 0(a0)
j rnl_loop
rnl_end:

# replace all back slashes with forward slashes in file path
back_to_forward_slash:
la a0, file_path
bfs_loop:
lbu a1, 0(a0)
beqz a1, bfs_end # exit if null reached
li t1, 92 # ascii back slash
beq a1, t1, delete_backslash # replace back slash with forward slash
addi a0, a0, 1
j bfs_loop
delete_backslash:
li a1, 47
sb a1, 0(a0)
j bfs_loop
bfs_end:

# removes the ending quote windows puts on their file paths
remove_quotes:
la a0, file_path
addi a0, a0, 1
quote_loop:
lbu a1, 0(a0)
beqz a1, quote_end # exit if null reached
li t1, 34 # ascii quote
beq a1, t1, delete_quotes # remove quote
addi a0, a0, 1
j quote_loop
delete_quotes:
sb zero, 0(a0)
j quote_loop
quote_end:

#argc_test: # argv stored at top of stack when program run, 0(sp) = argc: arg count, 4(sp) = argv(0): program name, 8(sp) = argv(1): file path
# a0 - a7 and s0 - s7 used for file read and message schedule
#lw s0, 0(sp)
#li s1, 2 # if argc < 2, error 1 (too few arguments [add error text?])
#blt s0, s1, exit_error1

file_open:
la a0, file_path
lbu a1, 0(a0)
li a2, 34
beq a1, a2, quote_open

li a1, 0 # set to read only
li a7, 1024 # open file at pointer in a1
ecall
bltz a0, exit_error1.1 #a0 is possitive if successful and negative if failed
j store_file_descriptor

# skips first byte if the first byte is a quote
quote_open:
addi a0, a0, 1
li a1, 0 # set to read only
li a7, 1024 # open file at pointer in a1
ecall
bltz a0, exit_error1.1 #a0 is possitive if successful and negative if failed

store_file_descriptor:
# a0 - file descriptor: used for reading from the file (from file_open)
sw a0, 32(sp)
ret

# end of initialization

# start of message schedule forming loop

file_read: # outputs 64 bytes of file data to t1 and bytes read to a0
lw a0, 32(sp) # load file descriptor from stack
la a1, file_data # spaces defined globally (address to store file data at)
li a2, 64 # bytes to read
li a7, 63 # read 64 bytes of file at file descriptor
ecall
bltz a0, exit_error1.2 #a0 is possitive if successful and negative if failed
mv t1, a1
sw a0, 44(sp) # save bytes read for output functions later

file_length_track:
lw a1, 36(sp) # load file_len reg 1
lw a2, 40(sp) # load file_len reg 2

li a3, 8
mul a3, a3, a0 # max value of 512 (a0 max is 64)
add a1, a1, a3 # increment reg 1 by file len (bytes) * 8 (bits/bytes) to get file length in bits

bnez a1, no_overflow # increments reg 2 by 1 if reg 1 == 0, which always happens at overflow since always adding 512
beqz a0, no_overflow # 0 byte read leads to bad retrigger without this line
addi  a2, a2, 1

no_overflow:
sw a1, 36(sp) # store file_len reg 1
sw a2, 40(sp) # store file_len reg 2

store_ret_addr:
addi sp, sp, -4
sw ra, 0(sp)

# jump to end of program functions if  a0 (bytes read) < 64
li t2 64
blt a0, t2, message_schedule_64 # goes to case where file ends and between 63 and 56 bytes read (replace first x00 with x80 and create 2 message schedules,
		# the current one and one with all 0s and 2 word file length)

# debug print bytes read
#li a7, 1 # print int
#ecall

message_schedule_form: # runs if bytes read = 64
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
j get_main_ret # loops (file not ended yet)

message_schedule_56: # runs if bytes read < 56
jal big_endian_word_load_56 # W[0]
mv a0, s7
bltz t0, end_sch_56 # test flag for end of file
jal big_endian_word_load_56 # W[1]
mv a1, s7
bltz t0, end_sch_56
jal big_endian_word_load_56 # W[2]
mv a2, s7
bltz t0, end_sch_56
jal big_endian_word_load_56 # W[3] 
mv a3, s7
bltz t0, end_sch_56
jal big_endian_word_load_56 # W[4] 
mv a4, s7
bltz t0, end_sch_56
jal big_endian_word_load_56 # W[5]
mv a5, s7
bltz t0, end_sch_56
jal big_endian_word_load_56 # W[6] 
mv a6, s7
bltz t0, end_sch_56
jal big_endian_word_load_56 # W[7] 
mv a7, s7
bltz t0, end_sch_56
jal big_endian_word_load_56 # W[8] 
mv s0, s7
bltz t0, end_sch_56
jal big_endian_word_load_56 # W[9] 
mv s1, s7
bltz t0, end_sch_56
jal big_endian_word_load_56 # W[10] 
mv s2, s7
bltz t0, end_sch_56
jal big_endian_word_load_56 # W[11] 
mv s3, s7
bltz t0, end_sch_56
jal big_endian_word_load_56 # W[12] 
mv s4, s7
bltz t0, end_sch_56
jal big_endian_word_load_56 # W[13]
mv s5, s7
bltz t0, end_sch_56 # will always succeed if the pc reaches this point

end_sch_56:
bgez t0, end_sch_64 # 1 more message schedule after if between 56 and 63 bytes read

lw s6, 40(sp) # file length reg 2 (ready to go alr)
lw s7, 36(sp) # file length reg 1 (ready to go alr)
la t0, k_const # reset k_const pointer for use in alg, will be incremented by 4 bytes for each const
jal sha256algorithm
j output # file ended, so output hex next

message_schedule_64: # runs if bytes read < 64
addi sp, sp, 4 # unallocate 4 bytes on stack, wont use return
mv t0, a0 # store bytes read in t0 since a0 now used for msg schedule

# set all message schedule registers to 0 for end of file data
li a0, 0
li a1, 0
li a2, 0
li a3, 0
li a4, 0
li a5, 0
li a6, 0
li a7, 0
li s0, 0
li s1, 0
li s2, 0
li s3, 0
li s4, 0
li s5, 0
li s6, 0
li s7, 0

li t2 56
j message_schedule_56 # goes to the case where file ends and <56 bytes read (replace first x00 with x80 and create 1 message schedule, 
		# leave all extra registers at 0 and add 2 word file length)

end_sch_64:
jal big_endian_word_load_56 # W[14]
mv s6, s7
li s7, 0
bltz t0, end_64
jal big_endian_word_load_56 # W[15]
bltz t0, end_64

end_64:
la t0, k_const # reset k_const pointer for use in alg, will be incremented by 4 bytes for each const
jal sha256algorithm

# call alg 1 more time with 0s and file 
li a0, 0
li a1, 0
li a2, 0
li a3, 0
li a4, 0
li a5, 0
li a6, 0
li a7, 0
li s0, 0
li s1, 0
li s2, 0
li s3, 0
li s4, 0
li s5, 0
lw s6, 40(sp) # file length reg 2 (ready to go alr)
lw s7, 36(sp) # file length reg 1 (ready to go alr)
la t0, k_const # reset k_const pointer for use in alg, will be incremented by 4 bytes for each const
jal sha256algorithm

j output # file ended, so output hex next

get_main_ret:
lw ra, 0(sp) # pull ret addr from stack
addi sp, sp, 4 # unallocate 4 bytes on stack
ret
#j exit_noerror

# end message schedule loop

big_endian_word_load: # requires data address at t1, stores word to s7 (W[15]) (overwrites data at s7)
li s7, 0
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

big_endian_word_load_56: # requires data address at t1, stores word to s7 (W[15]) (overwrites data at s7) (tests for null chars and shifts registers accordingly)
li s7, 0
lbu t2, 0(t1)
beqz t0, end_56
or s7, s7, t2
addi t1, t1, 1 # advances to next byte
addi t0, t0, -1 # decrement byte counter to detect end of file

# ran 4 times for 32 bits of data
slli s7, s7, 8 
lbu t2, 0(t1)
beqz t0, end_56
or s7, s7, t2
addi t1, t1, 1 
addi t0, t0, -1

slli s7, s7, 8 
lbu t2, 0(t1)
beqz t0, end_56
or s7, s7, t2
addi t1, t1, 1 
addi t0, t0, -1

slli s7, s7, 8 
lbu t2, 0(t1)
beqz t0, end_56
or s7, s7, t2
addi t1, t1, 1 
addi t0, t0, -1
ret

end_56:
addi t0, t0, -1 # set negative flag
lw t1, 44(sp) # load previous file length
# addi t1, t1, -1 # 3 - file length
li t2, 0x00000080 # padding 1
or s7, s7, t2 # add padded 1

li t2, 0x00000003 # get last 2 bits of a0 (stored in t0)
and t2, t2, t1 # last 2 bits of bytes read
li t1, 3
sub t2, t1, t2
li t1, 8
mul t2, t2, t1 # shift offset
sll s7, s7, t2
ret

sha256algorithm:
   # load initial hash values
    lw s8, 0(sp)
    lw s9, 4(sp)
    lw s10, 8(sp)
    lw s11, 12(sp)
    lw t3, 16(sp)
    lw t4, 20(sp)
    lw t5, 24(sp)
    lw t6, 28(sp)
    
    #temporary storage for round counter, sigma1/sigma0
    addi sp, sp, -16

    # Round counter starts at 0
    sw zero, 0(sp)

sha256_loop:
    # temp1 = h + K[i] + W[i]

    lw t1, 0(t0)
    add t6, t6, t1
    add t6, t6, a0

    # Sigma1(e) = rightrotate6(e)
    # XOR Rightrotate11(e) XOR rightrotate25(e)

    # right rotate 6
    srli t1, t3, 6
    slli t2, t3, 26
    or t1, t1, t2

    sw t1, 4(sp)

    # right rotate 11
    srli t1, t3, 11
    slli t2, t3, 21
    or t1, t1, t2

    lw t2, 4(sp)
    xor t1, t1, t2
    sw t1, 4(sp)

    # right rotate 25
    srli t1, t3, 25
    slli t2, t3, 7
    or t1, t1, t2

    lw t2, 4(sp)
    xor t1, t1, t2

    # Add Sigma1 to temp1
    add t6, t6, t1
 
    # Ch(e,f,g) = (e & f) ^ (~e & g)

    and t1, t3, t4
    not t2, t3
    and t2, t2, t5
    xor t1, t1, t2

    add t6, t6, t1

    # temp1 in t6

    # Sigma0(a) = rightrotate2(a)
    # XOR rightroate13(a) XOR right rotate 22(a)
 
    #right rotate 2
    srli t1, s8, 2
    slli t2, s8, 30
    or t1, t1, t2
    sw t1, 4(sp)

    # right rotate 13
    srli t1, s8, 13
    slli t2, s8, 19
    or t1, t1, t2

    lw t2, 4(sp)
    xor t1, t1, t2
    sw t1, 4(sp)

    # right rotate 22
    srli t1, s8, 22
    slli t2, s8, 10
    or t1, t1, t2

    lw t2, 4(sp)
    xor t1, t1, t2
    sw t1, 4(sp)
   
    # Maj(a,b,c) = (a & b)
    # XOR (a & c) XOR (b & c)

    and t1, s8, s9
    and t2, s8, s10
    xor t1, t1, t2

    and t2, s9, s10
    xor t1, t1, t2

    # temp2 = Sigma0(a) + Maj(a,b,c)

    lw t2, 4(sp)
    add t1, t1, t2

    # t1 = temp2
    # t6 = temp1
 
    # Updating working variables
    add t2, t6, t1      # new a
    add t1, s11, t6     # new e

    mv t6, t5           # h = g
    mv t5, t4           # g = f
    mv t4, t3           # f = e
    mv t3, t1           # e = d + temp1

    mv s11, s10         # d = c
    mv s10, s9          # c = b
    mv s9, s8           # b = a
    mv s8, t2           # a = temp1 + temp2

    # Generatign next message word
    # W16 = W0 + sigma0(W1) + W9 + sigma1(W14)
  
    # sigma0(W1)= right rotate 7 ^ right rotate 18 ^ right shift unsigned by 3

    srli t1, a1, 7
    slli t2, a1, 25
    or t1, t1, t2
    sw t1, 4(sp)

    srli t1, a1, 18
    slli t2, a1, 14
    or t1, t1, t2

    lw t2, 4(sp)
    xor t1, t1, t2

    srli t2, a1, 3
    xor t1, t1, t2

    # store sigma0
    sw t1, 8(sp)

    # sigma1(W14)= right rotate 17 ^ right rotate 19 ^ unsiged shift right 10

    srli t1, s6, 17
    slli t2, s6, 15
    or t1, t1, t2
    sw t1, 4(sp)

    srli t1, s6, 19
    slli t2, s6, 13
    or t1, t1, t2

    lw t2, 4(sp)
    xor t1, t1, t2

    srli t2, s6, 10
    xor t1, t1, t2

    # Calculate W16 = W0 + sigma0(W1) + W9 + sigma1(W14)

    lw t2, 8(sp)
    add t1, t1, t2
    add t1, t1, a0
    add t1, t1, s1

    # t1 contains the new message word
   
    # Shift message schedule registers
    mv a0, a1
    mv a1, a2
    mv a2, a3
    mv a3, a4
    mv a4, a5
    mv a5, a6
    mv a6, a7
    mv a7, s0
    mv s0, s1
    mv s1, s2
    mv s2, s3
    mv s3, s4
    mv s4, s5
    mv s5, s6
    mv s6, s7
    mv s7, t1

    # Advance K pointer
    addi t0, t0, 4

    # Increment round counter
    lw t1, 0(sp)
    addi t1, t1, 1
    sw t1, 0(sp)

    li t2, 64
    blt t1, t2, sha256_loop #jumps back to the loop for next round. No pass if last round executed

    # Restoring stack pointer
    addi sp, sp, 16
  
    # Add initial hash values and store new hash
 
    lw t1, 0(sp)
    add s8, s8, t1
    sw s8, 0(sp)

    lw t1, 4(sp)
    add s9, s9, t1
    sw s9, 4(sp)

    lw t1, 8(sp)
    add s10, s10, t1
    sw s10, 8(sp)

    lw t1, 12(sp)
    add s11, s11, t1
    sw s11, 12(sp)

    lw t1, 16(sp)
    add t3, t3, t1
    sw t3, 16(sp)

    lw t1, 20(sp)
    add t4, t4, t1
    sw t4, 20(sp)
    
    lw t1, 24(sp)
    add t5, t5, t1
    sw t5, 24(sp)

    lw t1, 28(sp)
    add t6, t6, t1
    sw t6, 28(sp)

    ret

output: # hex function, splash text, etc
la a0, hash_text
li a7, 4 # print string
ecall # prints hash splash text

mv s5, sp
addi s5, s5, 48

jal print_hex_hash # print s8 (a)
mv s8, s9 # move b into s8
jal print_hex_hash # print b
mv s8, s10 # move c into s8
jal print_hex_hash # print c
mv s8, s11 # move d into s8
jal print_hex_hash # print d
mv s8, t3 # move e into s8
jal print_hex_hash # print e
mv s8, t4 # move f into s8
jal print_hex_hash # print f
mv s8, t5 # move g into s8
jal print_hex_hash # print g
mv s8, t6 # move h into s8
jal print_hex_hash # print h

li a0, 0
sb a0, 112(sp)
li a0, 10
li a7, 11 # print new line
ecall

j exit_noerror # hopes and prayers that the hash is correct atp

print_hex_hash: # prints the contents of s8 in hex
# only ran first loop
li t1, 10  # used to compare digits from numbers
li t2, 0xF0000000 # byte, shifted to go next
li s7, 32 # shift offset (decrements by 4 each time)
li s6, 8 # loop count

j first_hex_loop

hex_loop: # ran every loop but first
srli, t2, t2, 4
first_hex_loop: # ran every loop
addi s7, s7, -4 # decrement sift offset
addi s6, s6, -1 # decrement loop count
and t0, t2, s8 # n byte of s8
srl t0, t0, s7 # move to start of register, gets value 0 - 15

blt t0, t1, digit # skip lc offset if s8 < 10
addi t0, t0, 39 # add 39 + 48 to get to lc letters (10 = 97)
digit:
addi t0, t0, 48 # add 48 to get to numbers (0 = 48)

mv a0, t0
sb a0, 0(s5)
addi s5, s5, 1
li a7, 11
ecall # print char

bnez s6, hex_loop # loop if loop count does not equal 0
ret

exit_noerror: # code 0
lw a0, 32(sp) # pull fd
li a7, 57
ecall # close file

compare_input: 
# restart program if user requests
la a0, compare_text
li a7, 4 # print string
ecall

la a0, restart_mem # pointer to where file path will be stored
li a1, 256 # max length
li a7, 8 # take string input from user
ecall

lbu t0, 0(a0)

# jump to main if y or Y
li t1, 89
beq t0, t1, compare_alg
li t1, 121
beq t0, t1, compare_alg

# jump to exit if n or N
li t1, 78
beq t0, t1, restart_input
li t1, 110
beq t0, t1, restart_input

# print error if else
la a0, restart_error
li a7, 4 # print string
ecall

j compare_input

compare_alg:
la a0, compare_prompt
li a7, 4 # print string
ecall

la a0, compare_mem # pointer to where file path will be stored
li a1, 256 # max length
li a7, 8 # take string input from user
ecall

# compare 2 file hashes and branch if 
la a0, compare_mem
mv a2, sp
addi a2, a2, 48
compare_loop:
lbu a1, 0(a0)
lbu a3, 0(a2)
li t0, 65 # ascii A
blt a1, t0, skip
li t0, 70 # ascii F
bgt a1, t0, skip
addi a1, a1, 32
skip:
beqz a3, compare_end # exit if null reached
bne a1, a3, fail_eq 
addi a0, a0, 1
addi a2, a2, 1
j compare_loop
fail_eq:
la a0, not_equal_text
li a7, 4 # print string
ecall
j compare_input

compare_end:
li t0, 10 # ascii newline
bne t0, a1, fail_eq # exit if null reached
la a0, equal_text
li a7, 4 # print string
ecall
j compare_input

restart_input:
# restart program if user requests
la a0, restart_text
li a7, 4 # print string
ecall

# Read filename
la a0, restart_mem # pointer to where file path will be stored
li a1, 256 # max length
li a7, 8 # take string input from user
ecall

lbu t0, 0(a0)

# jump to main if y or Y
li t1, 89
beq t0, t1, restart_program
li t1, 121
beq t0, t1, restart_program

# jump to exit if n or N
li t1, 78
beq t0, t1, exit_exit
li t1, 110
beq t0, t1, exit_exit

# print error if else
la a0, restart_error
li a7, 4 # print string
ecall

j restart_input

restart_program:
addi sp, sp, 116
j main

exit_exit:
li a0, 0
li a7, 93 # exit program with code 0
ecall

exit_error1.1: # file failed to open (file desrciptor < 0)
la a0, file_error_text
li a7, 4 # print string
ecall
j restart_input

exit_error1.2: # file failed to read (bytes read < 0)
la a0, read_error_text
li a7, 4 # print string
ecall

lw a0, 32(sp) # pull fd
li a7, 57
ecall # close file

addi sp, sp, 116 # release stack

li a0, 1
li a7, 93 # exit program with code 1
ecall
