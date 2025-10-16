
./benchmark.sh --m=W --S=28 --D=10240 --w=4 --T=1
sleep 60

timeout 1200 ./benchmark.sh --m="RPS" --S=28 --g=0.8 --c=100 --w=4 --T=1 --r=100000